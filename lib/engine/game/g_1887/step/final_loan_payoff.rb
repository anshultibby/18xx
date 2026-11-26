# frozen_string_literal: true

require_relative 'forced_payment'

module Engine
  module Game
    module G1887
      module Step
        # In the operating round after the first 7/E train, every company must
        # pay off all of its loans.
        class FinalLoanPayoff < ForcedPayment
          def description
            'Pay Off All Loans'
          end

          def owed(entity)
            return 0 unless @game.last_operating_round?

            entity.loans.sum(&:amount)
          end

          def payment_description(entity, amount)
            "#{entity.name} must pay off its loans for #{@game.format_currency(amount)}"
          end

          def after_payment(entity, _amount)
            @game.loans.concat(entity.loans)
            entity.loans.clear
          end
        end
      end
    end
  end
end
