# frozen_string_literal: true

require_relative 'buy_train'

module Engine
  module Game
    module G1887
      module Step
        # In a major's or railroad minor's first operating turn, after laying
        # track and tokens, it must buy the next available train (by emergency
        # money raising if necessary) and may run it straight away.
        class RocketTrain < BuyTrain
          def actions(entity)
            # The president acts here too when selling shares to raise money
            return [] unless rocketing?(current_entity)

            super
          end

          def description
            'Buy First Train'
          end

          def rocketing?(entity)
            entity.corporation? && entity == current_entity && !@game.industry?(entity) &&
              entity.operating_history.empty? && entity.trains.empty? && next_train
          end

          def next_train
            @game.depot.upcoming.first
          end

          def must_buy_train?(entity)
            rocketing?(entity)
          end

          def buyable_trains(_entity)
            [next_train]
          end

          # The next train itself, not an upgraded variant (an L, not a 2D)
          def buyable_train_variants(train, _entity)
            train.variants.values.select { |v| v[:name] == train.name }
          end

          def process_buy_train(action)
            raise GameError, "Must buy the next available train (#{next_train.name})" unless action.train == next_train
            if action.variant && action.variant != next_train.name
              raise GameError, "Must buy the #{next_train.name}, not an upgraded train"
            end

            super
            pass!
          end

          def skip!
            pass!
          end

          private

          # The rocketing company must take the next train, even when cheaper
          # discarded trains are available
          def check_for_cheapest_train(_train); end
        end
      end
    end
  end
end
