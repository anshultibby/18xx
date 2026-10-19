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

            super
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
