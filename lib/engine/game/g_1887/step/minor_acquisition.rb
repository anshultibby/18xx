# frozen_string_literal: true

require_relative '../../g_1822/step/minor_acquisition'

module Engine
  module Game
    module G1887
      module Step
        # Majors merge in railroad and industry minors as in 1822, except that
        # an industry gives the major its industry marker (and its loans).
        class MinorAcquisition < G1822::Step::MinorAcquisition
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

            super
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
