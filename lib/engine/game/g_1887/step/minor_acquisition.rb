# frozen_string_literal: true

require_relative '../../g_1822/step/minor_acquisition'

module Engine
  module Game
    module G1887
      module Step
        # Majors merge in railroad and industry minors as in 1822, except:
        # - a major may merge on its own first turn (the minor must still have
        #   operated twice);
        # - a railroad minor's token is kept, using one of the major's own
        #   tokens, if the major has one available (otherwise it is removed);
        # - an industry gives the major its industry marker (and its loans).
        class MinorAcquisition < G1822::Step::MinorAcquisition
          def can_acquire?(entity)
            return false if !entity.corporation? || entity.type != :major

            !potentially_mergeable(entity).empty?
          end

          def potentially_mergeable(entity)
            full = @game.industries_of(entity).size >= @game.class::MAX_MAJOR_INDUSTRIES
            super.reject { |minor| @game.industry?(minor) && full }
          end

          def entity_connects?(entity, minor)
            return super unless @game.industry?(minor)

            town = @game.hex_by_id(minor.coordinates).tile.towns.first
            !!@game.graph.connected_nodes(entity)[town]
          end

          def token_choices(entity)
            return { 'industry' => "Take #{@selected_minor.name}'s industry marker" } if @game.industry?(@selected_minor)

            if @game.available_major_tokens(entity).positive?
              { 'replace' => "Keep the minor's token (uses one of #{entity.id}'s tokens)" }
            else
              { 'remove' => "Remove the minor's token (#{entity.id} has no tokens left)" }
            end
          end

          # Minor 12 picks its city, so it has no home coordinates: use the
          # city its token is in
          def remove_minor_token
            minor_city = @selected_minor.tokens.first.city
            minor_city.delete_token!(@selected_minor.tokens.first,
                                     remove_slot: minor_city.slots > @game.min_city_slots(minor_city))
          end

          def extra_transfers(minor, entity)
            return unless @game.industry?(minor)

            @game.acquire_industry(entity, minor)
          end
        end
      end
    end
  end
end
