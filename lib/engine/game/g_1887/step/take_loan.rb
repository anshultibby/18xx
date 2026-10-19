# frozen_string_literal: true

require_relative '../../../step/base'

module Engine
  module Game
    module G1887
      module Step
        # Orchards may take $100 loans at any time during their turn. This step
        # never blocks, so the action stays available alongside the others.
        class TakeLoan < Engine::Step::Base
          def actions(entity)
            return [] unless entity == current_entity
            return [] unless @game.can_take_loan?(entity)

            %w[take_loan]
          end

          def blocks?
            false
          end

          def description
            'Take Loans'
          end

          def process_take_loan(action)
            @game.take_loan(action.entity, action.loan)
          end
        end
      end
    end
  end
end
