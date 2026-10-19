# frozen_string_literal: true

require_relative '../../../step/issue_shares'

module Engine
  module Game
    module G1887
      module Step
        # At the end of a stock round, each major with shares in the pool may
        # redeem any number of them at the current price.
        class PoolRedemption < Engine::Step::IssueShares
          def description
            'Redeem Shares from the Pool'
          end

          def pass_description
            'Done (Redeem)'
          end

          def actions(entity)
            return [] unless entity == current_entity
            return [] if redeemable_shares(entity).empty?

            %w[buy_shares pass]
          end

          def issuable_shares(_entity)
            []
          end

          def redeemable_shares(entity)
            @game.redeemable_shares(entity)
          end
        end
      end
    end
  end
end
