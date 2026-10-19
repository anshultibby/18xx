# frozen_string_literal: true

require_relative '../../../step/base'

module Engine
  module Game
    module G1887
      module Step
        # Pays $20 interest per loan at the end of the turn. There is nothing to
        # decide, so it always runs as a skip.
        class LoanInterest < Engine::Step::Base
          def actions(_entity)
            []
          end

          def description
            'Pay Loan Interest'
          end

          def skip!
            @game.pay_loan_interest(current_entity) if current_entity.corporation?
            pass!
          end
        end
      end
    end
  end
end
