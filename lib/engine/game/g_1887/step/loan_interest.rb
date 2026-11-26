# frozen_string_literal: true

require_relative 'forced_payment'

module Engine
  module Game
    module G1887
      module Step
        # $20 interest per loan at the end of the turn.
        class LoanInterest < ForcedPayment
          def description
            'Pay Loan Interest'
          end

          def owed(entity)
            @game.class::LOAN_INTEREST * entity.loans.size
          end

          def payment_description(entity, amount)
            loans = entity.loans.size
            "#{entity.name} pays #{@game.format_currency(amount)} interest on #{loans} loan#{'s' if loans > 1}"
          end
        end
      end
    end
  end
end
