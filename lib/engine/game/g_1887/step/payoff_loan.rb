# frozen_string_literal: true

require_relative '../../../step/base'

module Engine
  module Game
    module G1887
      module Step
        # After paying interest, a company may pay off any of its loans for
        # $100 each.
        class PayoffLoan < Engine::Step::Base
          def actions(entity)
            return [] unless entity == current_entity
            return [] if entity.loans.empty? || entity.cash < @game.loan_value

            %w[payoff_loan pass]
          end

          def description
            'Pay Off Loans'
          end

          def pass_description
            'Done (Loans)'
          end

          def process_payoff_loan(action)
            @game.payoff_loan(action.entity, action.loan)
            pass! if actions(action.entity).empty?
          end
        end
      end
    end
  end
end
