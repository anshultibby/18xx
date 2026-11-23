# frozen_string_literal: true

require_relative '../../g_1822/step/buy_train'

module Engine
  module Game
    module G1887
      module Step
        class BuyTrain < G1822::Step::BuyTrain
          def actions(entity)
            # Industries may hold trains (they never run them) from phase 3
            return [] if @game.industry?(entity) && !@game.phase.status.include?('can_buy_trains')

            actions = super
            return actions if actions.empty? || !logging_railcar(entity)

            actions + %w[buy_company]
          end

          # The Logging Railcar, if another company holds it
          def logging_railcar(entity)
            company = @game.company_by_id(@game.class::COMPANY_LOGGING_RAILCAR)
            return if !company || company.closed?

            owner = company.owner
            company if owner&.corporation? && owner != entity
          end

          def process_buy_company(action)
            entity = action.entity
            company = action.company
            price = action.price
            raise GameError, "#{entity.name} cannot buy #{company.name}" if company != logging_railcar(entity)

            max = [@game.class::LOGGING_RAILCAR_MAX_PRICE, entity.cash].min
            unless price.between?(0, max)
              raise GameError, "Price must be between #{@game.format_currency(0)} and #{@game.format_currency(max)}"
            end

            seller = company.owner
            seller.companies.delete(company)
            company.owner = entity
            entity.companies << company
            entity.spend(price, seller) if price.positive?
            @log << "#{entity.name} buys #{company.name} from #{seller.name} for #{@game.format_currency(price)}"
          end

          def process_buy_train(action)
            super

            # 1822 starts phase 2 when the first L is bought or upgraded as a
            # '2'; in 1887 the variant is the '2D'.
            return if @game.phase.name.to_i > 1 || action.train.name != @game.class::PHASE_2_TRAIN

            train = action.train
            @game.phase.buying_train!(action.entity,
                                      Engine::Train.new(name: train.name, distance: train.distance, price: train.price),
                                      train.owner)
          end
        end
      end
    end
  end
end
