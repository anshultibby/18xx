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

          # A major that cannot pay its interest must borrow to do so; only
          # when it has no loan room does its president pay.
          def skip!
            entity = current_entity
            if entity&.corporation? && entity.type == :major
              owed = owed(entity)
              @game.take_loan(entity, nil) while entity.cash < owed && @game.can_take_loan?(entity)
              @interest_due = owed
            end
            super
          ensure
            @interest_due = nil
          end

          def owed(entity)
            @interest_due || (@game.class::LOAN_INTEREST * entity.loans.size)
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
