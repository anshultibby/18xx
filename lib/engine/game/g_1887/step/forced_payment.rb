# frozen_string_literal: true

require_relative '../../../step/base'
require_relative '../../../step/emergency_money'

module Engine
  module Game
    module G1887
      module Step
        # A payment the operating company cannot refuse. The treasury pays what
        # it can and the president covers the rest. If the president is short,
        # they must sell shares (emergency money raising); anything still owed
        # after that becomes a player loan, as in 1822.
        class ForcedPayment < Engine::Step::Base
          include Engine::Step::EmergencyMoney

          def owed(_entity)
            raise NotImplementedError
          end

          # Do whatever the payment buys, once it has been paid
          def after_payment(_entity, _amount); end

          def actions(entity)
            corporation = current_entity
            return [] unless corporation&.corporation?
            return [] unless needs_emergency_money?(corporation)
            return [] unless [corporation, corporation.owner].include?(entity)

            %w[sell_shares]
          end

          def skip!
            corporation = current_entity
            pay!(corporation) if corporation&.corporation? && owed(corporation).positive?
            pass!
          end

          def process_sell_shares(action)
            super
            skip! unless needs_emergency_money?(current_entity)
          end

          def needed_cash(_seller)
            owed(current_entity) - current_entity.cash
          end

          def available_cash(seller)
            seller.cash
          end

          private

          def shortfall(corporation)
            owed(corporation) - corporation.cash - corporation.owner.cash
          end

          def needs_emergency_money?(corporation)
            return false unless owed(corporation).positive?
            return false unless shortfall(corporation).positive?

            president = corporation.owner
            @game.corporations.any? do |c|
              @game.bundles_for_corporation(president, c).any? { |b| can_sell?(president, b) }
            end
          end

          def pay!(corporation)
            amount = owed(corporation)
            president = corporation.owner
            from_treasury = [corporation.cash, amount].min
            from_president = amount - from_treasury
            @game.take_player_loan(president, from_president - president.cash) if from_president > president.cash

            corporation.spend(from_treasury, @game.bank) if from_treasury.positive?
            president.spend(from_president, @game.bank) if from_president.positive?
            paid = [from_treasury.positive? && "#{corporation.name} #{@game.format_currency(from_treasury)}",
                    from_president.positive? && "#{president.name} #{@game.format_currency(from_president)}"]
            @log << "#{payment_description(corporation, amount)} (paid by #{paid.select(&:itself).join(' and ')})"
            after_payment(corporation, amount)
          end
        end
      end
    end
  end
end
