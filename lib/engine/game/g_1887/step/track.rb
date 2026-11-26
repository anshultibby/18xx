# frozen_string_literal: true

require_relative '../../g_1822/step/track'

module Engine
  module Game
    module G1887
      module Step
        class Track < G1822::Step::Track
          def round_state
            super.merge(wineries_resorts_started: 0)
          end

          def setup
            super
            # Industries are judged against the phase at the start of the track step
            @game.industry_track_color = @game.industry_target_color
            @round.wineries_resorts_started = 0
          end

          def actions(entity)
            return [] if @game.final_operating_rounds?

            super
          end

          def can_lay_tile?(entity)
            return true if @game.industries_of(entity).any? { |i| !home_tiles(entity, i).empty? }
            return super unless @game.industry?(entity)

            # Industries have no tokens; they lay track from their home tile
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
            if (industry = @game.industry_at(entity, hex))
              return home_tiles(entity, industry).empty? ? nil : hex.neighbors.keys
            end
            if @game.industry?(entity) && @game.must_upgrade_industry_home?(entity)
              # An out-of-phase industry that can afford it must spend its tile
              # lay bringing its home tile up to phase
              return nil
            end

            super
          end

          # Majors may also lay track out from their industries
          def hex_neighbors(entity, hex)
            edges = super
            @game.industries_of(entity).each do |industry|
              more = @game.graph_for_entity(industry).connected_hexes(industry)[hex]
              edges = (edges || []) | more if more
            end
            edges
          end

          def potential_tiles(entity_or_entities, hex)
            entity = Array(entity_or_entities).first
            if (industry = @game.industry_at(entity, hex))
              return home_tiles(entity, industry)
            end

            super
          end

          def legal_tile_rotation?(entity_or_entities, hex, tile)
            entity = Array(entity_or_entities).first
            return (hex.tile.exits - tile.exits).empty? if @game.industry_at(entity, hex)

            super
          end

          def home_tiles(entity, industry)
            @game.industry_home_tiles(industry, entity)
          end

          def process_lay_tile(action)
            entity = action.entity
            hex = action.hex
            return super unless (industry = @game.industry_at(entity, hex))

            special = @game.winery_or_resort_tile(industry)&.name == action.tile.name
            cost = special ? @game.winery_resort_cost(entity) : @game.industry_home_upgrade_cost(industry)
            raise GameError, "#{entity.name} cannot afford #{@game.format_currency(cost)}" if cost > entity.cash

            old_tile = hex.tile
            first_lay = old_tile.color == :white && !special
            @game.upgrading_industry_home = true
            begin
              lay_tile(action, extra_cost: cost)
            ensure
              @game.upgrading_industry_home = false
            end
            @game.industry_tile_bonus(entity, action.tile, yellow: first_lay)
            if special
              @game.used_tourism_grant(entity)
              @round.wineries_resorts_started += 1
              @log << "#{industry.name} becomes a #{@game.lumber?(industry) ? 'resort' : 'winery'}"
            end

            # An industry's home upgrade is its tile lay, however many colors it
            # jumps; a major's industry upgrades are in addition to its lays.
            if @game.industry?(entity)
              @round.upgraded_track = true if track_upgrade?(old_tile, action.tile, hex)
              @round.num_upgraded_track += 1 if track_upgrade?(old_tile, action.tile, hex)
              @round.num_laid_track += 1
              @round.laid_hexes << hex
            end
            pass! unless can_lay_tile?(entity)
            @game.after_lay_tile(hex, old_tile, action.tile)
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
