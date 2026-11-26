# frozen_string_literal: true

require_relative '../../../round/operating'

module Engine
  module Game
    module G1887
      module Round
        # End-of-stock-round redemptions, majors in descending share price.
        # Built on the operating round so the corporation's redeem buttons
        # render, but without any of its operating side effects.
        class Redemption < Engine::Round::Operating
          def self.short_name
            'RS'
          end

          def name
            'Redemptions'
          end

          # Unlike an operating round: no company payouts, home tokens or
          # per-OR resets
          def setup
            @current_operator = nil
            after_setup
          end

          def select_entities
            @game.redemption_corporations
          end

          def start_operating
            entity = @entities[@entity_index]
            return next_entity! if skip_entity?(entity)

            @current_operator = entity
            @current_operator_acted = false
            skip_steps
            next_entity! if finished?
          end

          def after_end_of_turn(_operator); end
        end
      end
    end
  end
end
