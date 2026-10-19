# frozen_string_literal: true

require_relative '../../g_1822/step/track'

module Engine
  module Game
    module G1887
      module Step
        class Track < G1822::Step::Track
          def actions(entity)
            return [] if @game.final_operating_rounds?

            super
          end

          # Industries have no tokens; they lay track from their home tile.
          def can_lay_tile?(entity)
            return super unless @game.industry?(entity)

            action = get_tile_lay(entity)
            !!action && buying_power(entity) >= action[:cost] && (action[:lay] || action[:upgrade])
          end

          # Industry tiles keep the same track and value as they move through
          # the phases, so the usual "new track or new value" rule can't apply.
          def check_track_restrictions!(entity, old_tile, new_tile)
            return if @game.upgrading_industry_home

            super
          end

          def available_hex(entity_or_entities, hex)
            entity = Array(entity_or_entities).first
            return super unless @game.industry?(entity)

            home = @game.hex_by_id(entity.coordinates)
            # An industry that is out of phase and can afford it must spend its
            # tile lay bringing its home tile up to phase.
            return (hex == home ? home.neighbors.keys : nil) if @game.must_upgrade_industry_home?(entity)

            super
          end

          def potential_tiles(entity_or_entities, hex)
            entity = Array(entity_or_entities).first
            return @game.industry_home_tiles(entity) if @game.industry_home?(entity, hex)

            super
          end

          def legal_tile_rotation?(entity_or_entities, hex, tile)
            entity = Array(entity_or_entities).first
            return (hex.tile.exits - tile.exits).empty? if @game.industry_home?(entity, hex)

            super
          end

          def process_lay_tile(action)
            entity = action.entity
            return super unless @game.industry_home?(entity, action.hex)

            cost = @game.industry_home_upgrade_cost(entity)
            raise GameError, "#{entity.name} cannot afford #{@game.format_currency(cost)}" if cost > entity.cash

            old_tile = action.hex.tile
            @game.upgrading_industry_home = true
            begin
              lay_tile(action, extra_cost: cost)
            ensure
              @game.upgrading_industry_home = false
            end
            # The home upgrade, however many colors it jumps, is the tile lay
            if track_upgrade?(old_tile, action.tile, action.hex)
              @round.upgraded_track = true
              @round.num_upgraded_track += 1
            end
            @round.num_laid_track += 1
            @round.laid_hexes << action.hex
            @game.industry_tile_bonus(entity, action.tile)
            pass! unless can_lay_tile?(entity)
            @game.after_lay_tile(action.hex, old_tile, action.tile)
          end

          def lay_tile_action(action, entity: nil, spender: nil)
            super
            @game.industry_tile_bonus(action.entity, action.tile)
          end
        end
      end
    end
  end
end
