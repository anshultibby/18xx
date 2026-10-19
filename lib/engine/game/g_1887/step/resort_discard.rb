# frozen_string_literal: true

require_relative '../../../step/base'

module Engine
  module Game
    module G1887
      module Step
        # At the start of train buying, a major discards one train for each
        # winery or resort it started during this turn's track step.
        class ResortDiscard < Engine::Step::Base
          def actions(_entity)
            []
          end

          def description
            'Discard Trains for Wineries/Resorts'
          end

          def skip!
            entity = current_entity
            count = @round.respond_to?(:wineries_resorts_started) ? @round.wineries_resorts_started.to_i : 0
            # TODO: let the president choose which train to discard
            count.times do
              train = entity.trains.reject { |t| @game.extra_train?(t) }.min_by(&:price)
              break unless train

              @game.depot.reclaim_train(train)
              @log << "#{entity.name} discards a #{train.name} train for starting a winery or resort"
            end
            pass!
          end
        end
      end
    end
  end
end
