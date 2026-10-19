# frozen_string_literal: true

require_relative 'forced_payment'

module Engine
  module Game
    module G1887
      module Step
        # An industry that could not bring its home tile into phase during
        # track laying must buy the upgrade after earning revenue.
        class IndustryUpgrade < ForcedPayment
          def description
            'Buy Industry Upgrade'
          end

          def owed(entity)
            return 0 unless @game.industry?(entity)

            @game.industry_home_upgrade_cost(entity)
          end

          def payment_description(entity, amount)
            "#{entity.name} must upgrade its home tile to #{@game.industry_target_color} for "\
              "#{@game.format_currency(amount)}"
          end

          def after_payment(entity, _amount)
            @game.lay_industry_home_upgrade!(entity)
          end
        end
      end
    end
  end
end
