# frozen_string_literal: true

require_relative '../../g_1822/step/dividend'

module Engine
  module Game
    module G1887
      module Step
        # Industries never run trains. An industry whose home tile is in phase
        # earns $20 plus one directly connected city and pays it 50/50 (moving
        # right); one that is out of phase earns nothing and moves left, then
        # must buy its home tile upgrade.
        class Dividend < G1822::Step::Dividend
          def total_revenue
            entity = current_entity
            return @game.industry_revenue(entity) if @game.industry?(entity)

            super
          end

          # A major's in-phase industries add to its train revenue and are
          # paid out, half-paid or withheld with it.
          def dividend_options(entity)
            with_industry_revenue(entity) { super }
          end

          def process_dividend(action)
            entity = action.entity
            with_industry_revenue(entity) { super }
            @game.pay_resort_bonus(entity)
          end

          def with_industry_revenue(entity)
            return yield if @game.industry?(entity)

            @game.extra_major_revenue = @game.major_industry_revenue(entity)
            begin
              yield
            ensure
              @game.extra_major_revenue = nil
            end
          end

          def skip!
            entity = current_entity
            return super unless @game.industry?(entity)

            revenue = total_revenue
            @log << "#{entity.name}'s home industry tile is not in phase and earns nothing" unless revenue.positive?
            # 1822's payout reads revenue from routes_revenue; industries have
            # no routes, so stand their revenue in for the payout.
            @game.industry_payout_revenue = revenue
            begin
              process_dividend(Action::Dividend.new(entity, kind: revenue.positive? ? 'half' : 'withhold'))
            ensure
              @game.industry_payout_revenue = nil
            end
          end
        end
      end
    end
  end
end
