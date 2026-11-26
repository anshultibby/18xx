# frozen_string_literal: true

require_relative '../../g_1822/step/buy_sell_par_shares'

module Engine
  module Game
    module G1887
      module Step
        class BuySellParShares < G1822::Step::BuySellParShares
          SUPER_PASS = 'super_pass'

          def actions(entity)
            # Player-owned privates with a choice (e.g. State Park) act here too
            return super if entity.company?
            return [] unless entity == current_entity
            # The super-pass holder must pass for the rest of the round
            return %w[pass] if @game.super_pass_holder == entity

            actions = super
            actions << 'choose' if choice_available?(entity) && !actions.empty?
            actions
          end

          def auto_actions(entity)
            return [Engine::Action::Pass.new(entity)] if @game.super_pass_holder == entity

            super if defined?(super)
          end

          # Taking the super-pass is the player's whole stock action
          def choice_available?(entity)
            entity.player? && @game.super_pass_holder.nil? && @round.current_actions.empty? && @bid_actions.zero?
          end

          def choices
            {
              SUPER_PASS => "Super-pass (take #{@game.format_currency(@game.class::SUPER_PASS_CASH)}, " \
                            'then pass for the rest of the round)',
            }
          end

          def choice_name
            'Super-pass'
          end

          def process_choose(action)
            entity = action.entity
            raise GameError, 'The super-pass is not available' unless choice_available?(entity)

            @game.take_super_pass(entity)
            pass!
          end

          # Concessions, minors and majors cannot be started in the final
          # (gray phase) stock round; privates can still be bought.
          def can_bid_company?(entity, company)
            return false if @game.no_new_companies? && company.id[0] != @game.class::COMPANY_PRIVATE_PREFIX

            super
          end

          def can_buy?(entity, bundle, available_cash: nil)
            return false unless super

            corporation = bundle.corporation
            return true if bundle.owner != corporation || corporation.owner == entity

            corporation.num_ipo_shares - bundle.num_shares >= @game.lobbyist_reserved_shares(corporation)
          end

          def get_par_prices(entity, corporation)
            super.select { |p| @game.par_box_available?(p) }
          end
        end
      end
    end
  end
end
