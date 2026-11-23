# frozen_string_literal: true

require_relative '../../g_1822/step/destination_token'

module Engine
  module Game
    module G1887
      module Step
        # As in 1822, but CPS has two destinations, each with its own token
        class DestinationToken < G1822::Step::DestinationToken
          def auto_actions(entity)
            hex = reachable_destination(entity)
            return [Engine::Action::Pass.new(entity)] unless hex

            [Engine::Action::HexToken.new(entity, hex: hex, token_type: available_tokens(entity).first.type)]
          end

          def available_hex(entity, hex)
            open_destinations(entity).include?(hex)
          end

          def open_destinations(entity)
            @game.destination_hexes(entity).map { |id| @game.hex_by_id(id) }.reject do |hex|
              hex.tile.cities.any? { |c| c.tokens.any? { |t| t&.corporation == entity && t.type == :destination } }
            end
          end

          def reachable_destination(entity)
            open_destinations(entity).find { |hex| connected?(entity, hex) }
          end

          def connected?(entity, hex)
            home_node = entity.tokens.first.city
            hex.tile.nodes.first&.walk(corporation: entity) do |path, _, _|
              return true if path.nodes.include?(home_node)
            end
            false
          end

          def destination_node_check?(entity)
            !reachable_destination(entity).nil?
          end

          def process_hex_token(action)
            entity = action.entity
            hex = action.hex
            token = available_tokens(entity).first
            raise GameError, 'Corporation does not have a destination token unused' unless token
            raise GameError, "#{hex.name} is not a destination of #{entity.name}" unless available_hex(entity, hex)
            if !@game.loading && !connected?(entity, hex)
              raise GameError, "Can't place the destination token on #{hex.name} because it is not connected"
            end

            @game.place_destination_token(entity, hex, token)
            @game.remove_extra_tokens!(hex.tile)
            pass! if !reachable_destination(entity) || available_tokens(entity).empty?
          end
        end
      end
    end
  end
end
