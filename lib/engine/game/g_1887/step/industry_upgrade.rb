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

          # Industries of `entity` that were behind the phase at the track step
          def behind(entity)
            return [] unless @game.industry?(entity)

            [entity].select { |i| upgrade_cost(i).positive? }
          end

          def upgrade_cost(industry)
            @game.industry_home_upgrade_cost(industry, @game.industry_track_color)
          end

          def owed(entity)
            behind(entity).sum { |i| upgrade_cost(i) }
          end

          def payment_description(entity, amount)
            "#{entity.name} must upgrade #{behind(entity).map(&:name).join(', ')} to "\
              "#{@game.industry_track_color} for #{@game.format_currency(amount)}"
          end

          def after_payment(entity, _amount)
            behind(entity).each { |i| @game.lay_industry_home_upgrade!(i, @game.industry_track_color) }
          end
        end

        # A major must buy the upgrades of its industries that were out of
        # phase at its track step, after buying trains, and its share price
        # moves left once for each of them.
        class MajorIndustryUpgrade < IndustryUpgrade
          def behind(entity)
            @game.industries_of(entity).select { |i| upgrade_cost(i).positive? }
          end

          def pay!(corporation)
            count = behind(corporation).size
            old_price = corporation.share_price
            count.times { @game.stock_market.move_left(corporation) }
            @game.log_share_price(corporation, old_price)
            super
          end
        end
      end
    end
  end
end
