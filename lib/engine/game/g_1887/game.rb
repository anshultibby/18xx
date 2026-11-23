# frozen_string_literal: true

require_relative '../g_1822/game'
require_relative '../../loan'
require_relative 'entities'
require_relative 'map'
require_relative 'meta'
require_relative 'round/industry_auction'
require_relative 'round/redemption'
require_relative 'round/stock'
require_relative 'step/acquire_company'
require_relative 'step/buy_sell_par_shares'
require_relative 'step/buy_train'
require_relative 'step/destination_token'
require_relative 'step/dividend'
require_relative 'step/final_loan_payoff'
require_relative 'step/industry_auction'
require_relative 'step/industry_upgrade'
require_relative 'step/loan_interest'
require_relative 'step/minor_acquisition'
require_relative 'step/payoff_loan'
require_relative 'step/pool_redemption'
require_relative 'step/resort_discard'
require_relative 'step/rocket_train'
require_relative 'step/take_loan'
require_relative 'step/track'

module Engine
  module Game
    module G1887
      class Game < G1822::Game
        include_meta(G1887::Meta)
        include G1887::Entities
        include G1887::Map

        CURRENCY_FORMAT_STR = '$%s'

        BANK_CASH = 99_999

        CERT_LIMIT = { 3 => 18, 4 => 14, 5 => 11, 6 => 10 }.freeze

        STARTING_CASH = { 3 => 700, 4 => 525, 5 => 420, 6 => 350 }.freeze

        # Unlimited bid cubes
        BIDDING_TOKENS = { '3': 99, '4': 99, '5': 99, '6': 99 }.freeze
        BIDDING_TOKENS_PER_ACTION = 1

        MIN_BID_INCREMENT = 20

        BIDDING_BOX_MINOR_COUNT = 3
        BIDDING_BOX_START_MINOR = nil

        STARTING_COMPANIES = [
          *PRIVATES.map(&:first),
          *RAILROAD_MINORS.map { |id, *| "M#{id}" },
          *INDUSTRIES.map { |id, *| "I#{id}" },
          *MAJORS.each_index.map { |i| "C#{i + 1}" },
        ].freeze

        STARTING_CORPORATIONS = [
          *RAILROAD_MINORS.map(&:first),
          *INDUSTRIES.map(&:first),
          *MAJORS.map(&:first),
        ].freeze

        COMPANY_INDUSTRY_PREFIX = 'I'
        INDUSTRY_IDS = INDUSTRIES.map(&:first).freeze
        INDUSTRIES_IN_AUCTION = 6
        INDUSTRY_BID_INCREMENT = 5
        INDUSTRY_PAR_PRICE = 30
        INDUSTRY_FLOAT_CASH = 60
        INDUSTRY_HOMES = INDUSTRIES.map(&:last).freeze
        INDUSTRY_BASE_REVENUE = 20
        # Laid by train companies on the homes of industries not in the game
        INDUSTRY_TOWN_TILES = %w[WA2 WA4 WA8].freeze
        INDUSTRY_UPGRADE_COST = { yellow: 50, green: 100, brown: 150 }.freeze
        INDUSTRY_TILE_COLORS = %i[white yellow green brown].freeze
        LUMBER_YELLOW_TILE_BONUS = 10
        MAX_MAJOR_INDUSTRIES = 3
        WINERY_TILE = 'WA11'
        RESORT_TILE = 'WA6'
        WINERY_RESORT_COST = 500
        RESORT_PRESIDENT_BONUS = 100
        PHASE_2_TRAIN = '2D'

        LOAN_VALUE = 100
        LOAN_INTEREST = 20
        TOTAL_LOANS = 30

        # After the first 7/E: one more OR, a final SR, then three final ORs
        GAME_END_CHECK = { custom: :current_or }.freeze
        GAME_END_REASONS_TEXT = Base::GAME_END_REASONS_TEXT.merge(
          custom: 'Three final operating rounds after the first 7/E train',
        ).freeze
        GAME_END_DESCRIPTION_REASON_MAP_TEXT = Base::GAME_END_DESCRIPTION_REASON_MAP_TEXT.merge(
          custom: 'Final operating rounds played',
        ).freeze
        FINAL_PHASE = 7
        FINAL_OPERATING_ROUNDS = 3

        STOCKMARKET_COLORS = Base::STOCKMARKET_COLORS.merge(
          par_1: :blue,
          par: :yellow,
        ).freeze
        MARKET_TEXT = Base::MARKET_TEXT.merge(
          par_1: 'Par (majors, and minors from phase 3)',
          par: 'Par (minors)',
        )

        MARKET = [
          %w[30 35 40 45 50p 60x 70x 80x 90x 100x 115 130 150 175 200 230 260 300 350 400 450 500],
        ].freeze

        PHASES = [
          {
            name: '1',
            on: '',
            train_limit: { minor: 2, major: 4 },
            tiles: [:yellow],
            status: ['minor_float_phase1'],
            operating_rounds: 1,
          },
          {
            name: '2',
            on: %w[2D 3D],
            train_limit: { minor: 2, major: 4 },
            tiles: [:yellow],
            status: %w[can_convert_concessions minor_float_phase2],
            operating_rounds: 2,
          },
          {
            name: '3',
            on: '3D',
            train_limit: { minor: 2, major: 4 },
            tiles: %i[yellow green],
            status: %w[can_buy_trains can_convert_concessions can_par minor_float_phase3on],
            operating_rounds: 2,
          },
          {
            name: '4',
            on: '4D+',
            train_limit: { minor: 1, major: 3 },
            tiles: %i[yellow green],
            status: %w[can_buy_trains can_convert_concessions can_par minor_float_phase3on],
            operating_rounds: 2,
          },
          {
            name: '5',
            on: '5',
            train_limit: { minor: 1, major: 3 },
            tiles: %i[yellow green brown],
            status: %w[can_buy_trains can_convert_concessions can_par minor_float_phase3on],
            operating_rounds: 2,
          },
          {
            name: '6',
            on: '6',
            train_limit: { minor: 1, major: 2 },
            tiles: %i[yellow green brown],
            status: %w[can_buy_trains can_convert_concessions can_par full_capitalisation minor_float_phase3on],
            operating_rounds: 2,
          },
          {
            name: '7',
            on: '7',
            train_limit: { minor: 1, major: 2 },
            tiles: %i[yellow green brown gray],
            status: %w[can_buy_trains full_capitalisation minor_float_phase3on],
            operating_rounds: 2,
          },
        ].freeze

        L_DISTANCE = [
          { 'nodes' => ['city'], 'pay' => 1, 'visit' => 1 },
          { 'nodes' => ['town'], 'pay' => 1, 'visit' => 1 },
        ].freeze

        TRAINS = [
          {
            name: 'L',
            distance: L_DISTANCE,
            num: 19,
            price: 60,
            rusts_on: '3D',
            variants: [
              {
                name: '2D',
                distance: 2,
                price: 120,
                rusts_on: '4D+',
                available_on: '1',
              },
            ],
          },
          {
            name: '3D',
            distance: 3,
            num: 4,
            price: 160,
            rusts_on: '6',
            events: [{ 'type' => 'close_unsold_concessions' }, { 'type' => 'ferry_green_slot' }],
          },
          # A "+" train becomes obsolete (rusts after its next run) instead of rusting
          { name: '3D+', distance: 3, num: 3, price: 160, obsolete_on: '6' },
          { name: '4D+', distance: 4, num: 2, price: 240, obsolete_on: '7' },
          { name: '5', distance: 5, num: 3, price: 400 },
          { name: '6', distance: 6, num: 2, price: 500, events: [{ 'type' => 'full_capitalisation' }] },
          {
            name: '7',
            distance: 7,
            num: 'unlimited',
            price: 600,
            variants: [{ name: 'E', distance: 99, multiplier: 2, price: 1000 }],
          },
          # Private trains: P1 (a permanent 4D) and P2 (a special permanent 2D)
          { name: '4DP', distance: 4, num: 1, price: 0 },
          { name: '2DP', distance: 2, num: 1, price: 0 },
        ].freeze

        UPGRADE_COST_L_TO_2 = 80

        EVENTS_TEXT = {
          'close_unsold_concessions' =>
            ['Concession auctions end', 'Unsold concessions are removed; their majors may be started directly'],
          'ferry_green_slot' => ['Second ferry token spot', 'Each ferry gains its second token spot'],
        }.freeze

        # Industries are already running, so an empty first stock round
        # doesn't stall the game the way it would in 1822
        GAME_END_ON_NOTHING_SOLD_IN_SR1 = false

        FERRY_HEXES = %w[E9 G9 J12].freeze
        GRAND_COULEE_HEX = 'K21'
        GRAND_COULEE_BOLT_VALUE = 20
        # Power bolts printed on the map: one each, two in Seattle
        BOLTS = { 'J22' => 1, 'M15' => 1, 'I15' => 1, 'D10' => 1, 'C5' => 1, 'G13' => 2 }.freeze

        SUPER_PASS_CASH = 20
        PAR_BOXES_PER_PRICE = 2
        SELL_MOVEMENT = :none

        EXCHANGE_TOKENS = MAJORS.to_h { |sym, *| [sym, 0] }.freeze
        TWO_HOME_CORPORATION = 'NP'
        MINOR_12_ID = '12'
        MINOR_12_HOME_HEX = 'G13'

        PRIVATE_TRAINS = %w[P1 P2].freeze
        EXTRA_TRAINS = %w[2DP].freeze
        EXTRA_TRAIN_PERMANENTS = %w[2DP].freeze
        EXTRA_TRAIN_PULLMAN = nil
        LOCAL_TRAINS = %w[L].freeze
        # Privates pay their owner $10 only while held by a player
        PRIVATE_REMOVE_REVENUE = PRIVATES.map(&:first).freeze
        PRIVATE_MAIL_CONTRACTS = %w[].freeze
        PRIVATE_PHASE_REVENUE = %w[].freeze
        # Phase from which a company may acquire each private, and which kinds
        PRIVATE_COMPANIES_ACQUISITION = {
          'P1' => { acquire: %i[major minor], phase: 4 },
          'P2' => { acquire: %i[major minor], phase: 2 },
          'P3' => { acquire: %i[major minor], phase: 6 },
          'P4' => { acquire: %i[major minor], phase: 1 },
          'P5' => { acquire: %i[major minor], phase: 3 },
          'P6' => { acquire: %i[major], phase: 2 },
          'P7' => { acquire: %i[major], phase: 2 },
          'P8' => { acquire: %i[major minor], phase: 1 },
          'P9' => { acquire: %i[major], phase: 2 },
          'P10' => { acquire: %i[major minor], phase: 2 },
          'P11' => { acquire: %i[major minor], phase: 1 },
          'P12' => { acquire: %i[major minor], phase: 1 },
          'P13' => { acquire: %i[major minor], phase: 1 },
          'P14' => { acquire: %i[major minor], phase: 1 },
          'P15' => { acquire: %i[major], phase: 2 },
          'P16' => { acquire: %i[major minor], phase: 1 },
          'P17' => { acquire: %i[major minor], phase: 1 },
        }.freeze
        COMPANY_LOGGING_RAILCAR = 'P4'
        COMPANY_PENITENTIARY = 'P5'
        COMPANY_STATE_PARK = 'P8'
        COMPANY_LOBBYISTS = 'P9'
        COMPANY_CAPITAL_INFUSION = 'P10'
        COMPANY_ECOTOURISM = 'P15'
        COMPANY_LATE_INDUSTRY = 'P16'
        COMPANY_TOURISM_GRANT = 'P17'
        LOGGING_RAILCAR_BONUS = 20
        LOGGING_RAILCAR_MAX_PRICE = 100
        LATE_INDUSTRY_CASH_STEP = 20
        PENITENTIARY_BONUS = 30
        PENITENTIARY_HEXES = { 'C1' => 'Aberdeen', 'E21' => 'Tri-Cities' }.freeze
        ECOTOURISM_BONUS = 20
        TOURISM_GRANT_DISCOUNT = 150
        CAPITAL_INFUSION_STEP = 50
        LOBBYIST_SHARES = 1
        LOBBYIST_SHARES_WITH_OLYMPIA = 2
        OLYMPIA_HEX = 'C5'
        STATE_PARK_TILES = { lumber: 'WA16', orchard: 'WA17' }.freeze
        COMPANY_MTONR = nil
        COMPANY_LCDR = nil
        COMPANY_EGR = nil
        COMPANY_DOUBLE_CASH = nil
        COMPANY_GSWR = nil
        COMPANY_BER = nil
        COMPANY_LSR = nil
        COMPANY_10X_REVENUE = nil
        COMPANY_OSTH = nil
        COMPANY_LUR = nil
        COMPANY_CHPR = nil
        COMPANY_5X_REVENUE = nil
        COMPANY_HSBC = nil
        COMPANY_SHORT_NAMES = {
          **PRIVATES.to_h { |sym, name, _| [sym, "#{sym} (#{name})"] },
          **RAILROAD_MINORS.to_h { |id, *| ["M#{id}", id] },
          **MAJORS.each_with_index.to_h { |(sym, *), i| ["C#{i + 1}", "C#{i + 1} (#{sym})"] },
        }.freeze

        DOUBLE_HEX = %w[].freeze
        CARDIFF_HEX = nil
        LONDON_HEX = nil
        ENGLISH_CHANNEL_HEX = nil
        FRANCE_HEX = nil
        MERTHYR_TYDFIL_PONTYPOOL_HEX = nil
        MINOR_14_ID = nil
        PENDING_HOME_TOKENERS = [].freeze
        UPGRADEABLE_S_HEX_NAME = nil

        def company_header(company)
          return 'INDUSTRY' if company.id[0] == self.class::COMPANY_INDUSTRY_PREFIX

          super
        end

        def price_movement_chart
          [
            ['Action', 'Share Price Change'],
            ['Dividend 0 or withheld', '1 ←'],
            ['Dividend < share price', 'none'],
            ['Dividend ≥ share price, < 2x share price', '1 →'],
            ['Dividend ≥ 2x share price', '2 →'],
            ['Minor or industry pays a dividend', '1 →'],
            ['Industry out of phase (earns nothing)', '1 ←'],
            ['Each share sold, if the seller is still president', '1 ←'],
            ['Each share left in the pool after end-of-SR redemptions', '1 ←'],
            ["Each of a major's industries out of phase at its track step", '1 ←'],
            ['Corporation sold out at end of SR', '1 →'],
          ]
        end

        def setup_game_specific
          setup_ferries
        end

        # A ferry can be reached like any city (so a major can token it), but
        # only a major with its own token there may lay track or run past it.
        def setup_ferries
          self.class::FERRY_HEXES.each do |id|
            hex_by_id(id).tile.cities.first.define_singleton_method(:blocks?) do |corporation|
              next false unless corporation

              !(corporation.corporation? && corporation.type == :major && tokened_by?(corporation))
            end
          end
        end

        # On a tile with both through track and spokes, a route may leave the
        # town by a spoke only if it starts there. The engine only stops walks
        # arriving on a terminal path, so without this the auto-router keeps
        # extending routes that can never be legal.
        module SpokeTown
          def walk(visited_paths: {}, skip_paths: nil, **opts, &block)
            unless visited_paths.empty?
              spokes = paths.select(&:terminal?).to_h { |p| [p, true] }
              skip_paths = skip_paths ? skip_paths.merge(spokes) : spokes
            end
            super(visited_paths: visited_paths, skip_paths: skip_paths, **opts, &block)
          end
        end

        def init_tiles
          super.each { |tile| extend_spoke_towns(tile) }
        end

        def add_extra_tile(tile)
          super.tap { |new_tile| extend_spoke_towns(new_tile) }
        end

        def extend_spoke_towns(tile)
          tile.towns.each do |town|
            town.extend(SpokeTown) if town.paths.any?(&:terminal?) && !town.paths.all?(&:terminal?)
          end
        end

        def company_tax_haven_bundle(choice); end

        def company_tax_haven_payout(entity, per_share); end

        # Privates don't count towards the certificate limit
        def num_certs_modification(entity)
          return 0 unless entity.player?

          -entity.companies.count { |c| c.id[0] == self.class::COMPANY_PRIVATE_PREFIX }
        end

        # A major may upgrade one tile or lay two yellow tiles, in every phase
        def tile_lays(entity)
          operator = entity.company? ? entity.owner : entity
          return self.class::MAJOR_TILE_LAYS if operator&.corporation? && operator.type == :major

          super
        end

        def set_private_revenues; end

        def init_round
          @log << "-- Industry auction: #{@auction_industries.map(&:name).join(', ')}"
          G1887::Round::IndustryAuction.new(self, [G1887::Step::IndustryAuction])
        end

        attr_reader :endgame_stage, :super_pass_holder

        def stock_round
          G1887::Round::Stock.new(self, [
            G1822::Step::DiscardTrain,
            G1887::Step::BuySellParShares,
          ])
        end

        def take_super_pass(player)
          @super_pass_holder = player
          @bank.spend(self.class::SUPER_PASS_CASH, player)
          @log << "#{player.name} takes the super-pass and #{format_currency(self.class::SUPER_PASS_CASH)}, "\
                  'and must pass for the rest of the stock round'
        end

        def return_super_pass
          @super_pass_holder = nil
        end

        def remove_unbid_private(company)
          return if company.owner

          company.close!
          @companies.delete(company)
          @log << "#{company.name} received no bids and is removed from the game"
        end

        def no_new_companies?
          @phase.name.to_i >= self.class::FINAL_PHASE
        end

        # Each major par price has two boxes; each box can be used once
        def par_box_available?(share_price)
          par_box_usage[share_price.price] < self.class::PAR_BOXES_PER_PRICE
        end

        def par_box_usage
          @par_box_usage ||= Hash.new(0)
        end

        def after_par(corporation)
          super
          return unless corporation.type == :major

          price = corporation.par_price.price
          par_box_usage[price] += 1
          @log << "#{corporation.name} takes a #{format_currency(price)} par box "\
                  "(#{self.class::PAR_BOXES_PER_PRICE - par_box_usage[price]} left)"
        end

        # A sale by players drops the price one space per share only if the
        # seller is still president afterwards; issuing drops it per share.
        def sell_shares_and_change_price(bundle, allow_president_change: true, swap: nil, movement: nil)
          corporation = bundle.corporation
          seller = bundle.owner
          old_price = corporation.share_price
          super(bundle, allow_president_change: allow_president_change, swap: swap, movement: :none)
          return if seller.player? && !corporation.president?(seller)

          bundle.num_shares.times { @stock_market.move_left(corporation) }
          log_share_price(corporation, old_price)
        end

        # Majors that may redeem pool shares at the end of a stock round,
        # highest share price first
        def redemption_corporations
          @corporations
            .select { |c| c.type == :major && c.floated? && !@share_pool.shares_of(c).empty? }
            .sort_by { |c| [-c.share_price.price, @corporations.index(c)] }
        end

        # After redemptions, the price drops one space per share left in the pool
        def apply_pool_share_drops
          @corporations.select { |c| c.type == :major && c.floated? }.each do |corporation|
            in_pool = @share_pool.shares_of(corporation).sum(&:num_shares)
            next if in_pool.zero?

            old_price = corporation.share_price
            in_pool.times { @stock_market.move_left(corporation) }
            log_share_price(corporation, old_price)
          end
        end

        def event_ferry_green_slot!
          self.class::FERRY_HEXES.each do |id|
            city = hex_by_id(id).tile.cities.first
            city.tokens << nil
            city.instance_variable_set(:@slots, city.slots)
          end
          @log << '-- Each ferry gains its second token spot --'
        end

        # --- Privates with a one-off choice ---

        def company_choices(company, time)
          owner = company.owner
          case company.id
          when self.class::COMPANY_PENITENTIARY
            return {} if @penitentiary_hex || time != :track || !owner&.corporation?

            self.class::PENITENTIARY_HEXES.transform_values do |name|
              "+#{format_currency(self.class::PENITENTIARY_BONUS)} at #{name}"
            end
          when self.class::COMPANY_STATE_PARK
            state_park_choices(owner, time)
          when self.class::COMPANY_CAPITAL_INFUSION
            return {} if time != :track || !owner&.corporation?

            max = owner.owner.cash
            step = self.class::CAPITAL_INFUSION_STEP
            (1..(max / step)).to_h { |n| [(n * step).to_s, "Move #{format_currency(n * step)} to #{owner.name}"] }
          when self.class::COMPANY_LATE_INDUSTRY
            late_industry_choices(owner, time)
          else
            {}
          end
        end

        def company_made_choice(company, choice, _time)
          owner = company.owner
          case company.id
          when self.class::COMPANY_PENITENTIARY
            @penitentiary_hex = choice
            @log << "#{owner.name} uses #{company.name}: #{self.class::PENITENTIARY_HEXES[choice]} is worth "\
                    "#{format_currency(self.class::PENITENTIARY_BONUS)} more for everyone"
          when self.class::COMPANY_STATE_PARK
            state_park!(corporation_by_id(choice))
          when self.class::COMPANY_CAPITAL_INFUSION
            amount = choice.to_i
            owner.owner.spend(amount, owner)
            @log << "#{owner.owner.name} moves #{format_currency(amount)} into #{owner.name} (#{company.name})"
          when self.class::COMPANY_LATE_INDUSTRY
            if owner.player?
              id, amount = choice.split(':')
              late_industry_par!(owner, unopened_industries.find { |i| i.id == id }, amount.to_i)
            else
              industry = unopened_industries.find { |i| i.id == choice }
              unopened_industries.delete(industry)
              major_industries[owner.id] << industry
              @log << "#{owner.name} acquires the unopened #{industry.name} industry (#{company.name})"
            end
          end
          company.close!
        end

        # Once a company holds the Logging Railcar, other companies may buy it
        # from that company for $0-$100 during train buying.
        def company_bought(company, entity)
          super
          return if company.id != self.class::COMPANY_LOGGING_RAILCAR

          company.min_price = 0
          company.max_price = self.class::LOGGING_RAILCAR_MAX_PRICE
        end

        # The company purchase panel asks with no entity: offer the Logging
        # Railcar to the company buying trains.
        def purchasable_companies(entity = nil)
          return super if entity

          step = @round.active_step
          step.is_a?(G1887::Step::BuyTrain) ? [step.logging_railcar(step.current_entity)].compact : []
        end

        # Industries that never started and whose hex has no town tile
        def late_industries
          unopened_industries.select { |i| hex_by_id(i.coordinates).tile.preprinted }
        end

        # A major may take an unopened industry in its track step; a player may
        # start one in the stock round, funding it from their own cash.
        def late_industry_choices(owner, time)
          kind = ->(i) { lumber?(i) ? 'lumber mill' : 'orchard' }
          if owner&.corporation?
            return {} if time != :track || owner.type != :major
            return {} if industries_of(owner).size >= self.class::MAX_MAJOR_INDUSTRIES

            return late_industries.to_h { |i| [i.id, "Acquire #{i.name} (#{kind[i]})"] }
          end
          return {} if !owner&.player? || time != :stock_round

          step = self.class::LATE_INDUSTRY_CASH_STEP
          amounts = (self.class::INDUSTRY_FLOAT_CASH..owner.cash).step(step).to_a
          late_industries.each_with_object({}) do |industry, choices|
            amounts.each do |amount|
              choices["#{industry.id}:#{amount}"] = "Start #{industry.name} (#{kind[industry]}) with "\
                                                    "#{format_currency(amount)}"
            end
          end
        end

        # The player buys the industry's certificate at $30 and puts `amount`
        # in all into its treasury.
        def late_industry_par!(player, industry, amount)
          raise GameError, "#{player.name} cannot afford #{format_currency(amount)}" if amount > player.cash

          unopened_industries.delete(industry)
          @corporations << industry
          # Industries left out at setup were never in the id lookup cache
          @_corporations[industry.id] = industry
          share_price = @stock_market.market.first.find { |sp| sp&.price == self.class::INDUSTRY_PAR_PRICE }
          par_corporation(industry, share_price)
          @share_pool.buy_shares(player, industry.shares.first.to_bundle, allow_president_change: true)
          paid = industry.cash
          player.spend(amount - paid, industry) if amount > paid
          @log << "#{player.name} starts #{industry.name} with #{format_currency(amount)} (Late Industry)"
        end

        # A player (or company) owning State Park may turn one of its own
        # unmerged industries into a state park
        def state_park_choices(owner, time)
          president = owner&.corporation? ? owner.owner : owner
          return {} unless president&.player?

          in_stock_round = owner.player? && time == :stock_round
          in_track_step = owner.corporation? && time == :track
          return {} if !in_stock_round && !in_track_step

          @corporations.select { |c| industry?(c) && c.floated? && c.owner == president }
                       .to_h { |i| [i.id, "Turn #{i.name} into a state park (#{format_currency(i.share_price.price * 2)})"] }
        end

        def state_park!(industry)
          president = industry.owner
          value = industry.share_price.price * 2
          @bank.spend(value, president)
          owed = industry.loans.sum(&:amount)
          if owed.positive?
            from_treasury = [industry.cash, owed].min
            industry.spend(from_treasury, @bank) if from_treasury.positive?
            president.spend(owed - from_treasury, @bank) if owed > from_treasury
            @loans.concat(industry.loans)
            industry.loans.clear
          end

          hex = hex_by_id(industry.coordinates)
          old_tile = hex.tile
          tile = @tiles.find { |t| t.name == self.class::STATE_PARK_TILES[lumber?(industry) ? :lumber : :orchard] }
          tile.rotate!((0..5).find { |r| tile.rotate!(r) && (old_tile.exits - tile.exits).empty? })
          update_tile_lists(tile, old_tile)
          hex.lay(tile)
          @log << "#{industry.name} becomes a state park; #{president.name} receives #{format_currency(value)}"
          close_corporation(industry)
          clear_graph
        end

        # Lobbyists: other players cannot buy the owning company's last one (or
        # two, with a token in Olympia) treasury shares.
        def lobbyist_reserved_shares(corporation)
          return 0 unless corporation.companies.any? { |c| c.id == self.class::COMPANY_LOBBYISTS }

          olympia = hex_by_id(self.class::OLYMPIA_HEX).tile.cities.any? { |c| c.tokened_by?(corporation) }
          olympia ? self.class::LOBBYIST_SHARES_WITH_OLYMPIA : self.class::LOBBYIST_SHARES
        end

        def concession_corporation(company)
          corporation_by_id(company.abilities.find { |a| a.type == :exchange }.corporations.first)
        end

        def event_close_unsold_concessions!
          @companies.select { |c| c.id[0] == self.class::COMPANY_CONCESSION_PREFIX && !c.owner }.each do |company|
            concession_corporation(company).par_via_exchange = nil
            company.close!
            @companies.delete(company)
          end
          @log << '-- Concessions are no longer auctioned; unsold majors may be started directly --'
        end

        def next_round!
          case @round
          when G1887::Round::Stock
            return super if @finished

            if redemption_corporations.empty?
              apply_pool_share_drops
              super
            else
              @log << '-- Redemptions --'
              @round = G1887::Round::Redemption.new(self, [G1887::Step::PoolRedemption], round_num: @round.round_num)
            end
          when G1887::Round::Redemption
            apply_pool_share_drops
            @round = G1822::Round::Choices.new(self, choose_step, round_num: @round.round_num)
          when G1887::Round::IndustryAuction
            init_round_finished
            reorder_players_least_cash
            @round = new_stock_round
          when Engine::Round::Operating
            if @endgame_stage.nil? && @phase.name.to_i >= self.class::FINAL_PHASE
              # The OR in which the first 7/E arrived is over; play one more
              @endgame_stage = :last_or
              @log << '-- The first 7/E train has arrived: one more operating round, then the final stock round '\
                      'and three final operating rounds --'
              or_round_finished
              @round = new_operating_round(@round.round_num + 1)
            elsif @endgame_stage == :last_or
              @endgame_stage = :final_sr
              @turn += 1
              or_round_finished
              or_set_finished
              @round = new_stock_round
            else
              super
            end
          when G1822::Round::Choices
            super
            return unless @endgame_stage == :final_sr

            @endgame_stage = :final_ors
            @operating_rounds = self.class::FINAL_OPERATING_ROUNDS
          else
            super
          end
        end

        def last_operating_round?
          @endgame_stage == :last_or
        end

        def final_operating_rounds?
          @endgame_stage == :final_ors
        end

        def final_stock_round?
          @endgame_stage == :final_sr
        end

        # The game ends at the end of the third final operating round
        def game_end_check_custom?
          final_operating_rounds? && @round.is_a?(Engine::Round::Operating) &&
            @round.round_num >= self.class::FINAL_OPERATING_ROUNDS
        end

        # After the industry auction, the player with the least cash goes first.
        def reorder_players_least_cash
          current_order = @players.dup
          @players.sort_by! { |p| [p.cash, current_order.index(p)] }
          @log << "-- New player order: #{@players.map { |p| "#{p.name} (#{format_currency(p.cash)})" }.join(', ')}"
        end

        attr_accessor :upgrading_industry_home, :industry_payout_revenue, :extra_major_revenue
        attr_writer :industry_track_color

        def routes_revenue(routes)
          return @industry_payout_revenue if @industry_payout_revenue

          super + @extra_major_revenue.to_i
        end

        def operating_round(round_num)
          return final_operating_round(round_num) if final_operating_rounds?

          Engine::Round::Operating.new(self, [
            G1887::Step::TakeLoan,
            G1822::Step::DiscardTrain,
            G1822::Step::PendingToken,
            G1887::Step::AcquireCompany,
            G1822::Step::SpecialChoose,
            G1822::Step::SpecialTrack,
            G1822::Step::SpecialToken,
            G1887::Step::Track,
            G1887::Step::DestinationToken,
            G1822::Step::Token,
            G1887::Step::RocketTrain,
            G1822::Step::Route,
            G1887::Step::Dividend,
            G1887::Step::IndustryUpgrade,
            G1887::Step::ResortDiscard,
            G1887::Step::BuyTrain,
            G1887::Step::MajorIndustryUpgrade,
            G1887::Step::LoanInterest,
            G1887::Step::PayoffLoan,
            G1887::Step::FinalLoanPayoff,
            G1887::Step::MinorAcquisition,
            G1822::Step::PendingToken,
            G1822::Step::IssueShares,
          ], round_num: round_num)
        end

        def init_loans
          Array.new(self.class::TOTAL_LOANS) { |id| Loan.new(id, self.class::LOAN_VALUE) }
        end

        def loan_value(_entity = nil)
          self.class::LOAN_VALUE
        end

        # Orchards may hold one loan in yellow phases, two in green and three
        # from brown, regardless of whether their home tile is in phase.
        def maximum_loans(entity)
          orchards = orchards_owned(entity)
          return 0 if orchards.zero?

          phase = @phase.name.to_i
          per_orchard = if phase >= 5 then 3
                        elsif phase >= 3 then 2
                        else
                          1
                        end
          per_orchard * orchards
        end

        def can_take_loan?(entity)
          entity.corporation? && entity.loans.size < maximum_loans(entity) && !@loans.empty?
        end

        def interest_owed(entity)
          self.class::LOAN_INTEREST * entity.loans.size
        end

        def can_pay_interest?(entity, extra_cash = 0)
          entity.cash + extra_cash >= interest_owed(entity)
        end

        def corporation_show_loans?(corporation)
          orchards_owned(corporation).positive? || !corporation.loans.empty?
        end

        def take_loan(entity, loan)
          raise GameError, "#{entity.name} cannot take more loans" unless can_take_loan?(entity)

          loan ||= @loans.first
          @bank.spend(loan.amount, entity)
          entity.loans << loan
          @loans.delete(loan)
          @log << "#{entity.name} takes a loan of #{format_currency(loan.amount)} "\
                  "(#{entity.loans.size} of #{maximum_loans(entity)})"
        end

        def payoff_loan(entity, loan)
          loan ||= entity.loans.first
          raise GameError, "#{entity.name} has no such loan" unless entity.loans.include?(loan)
          raise GameError, "#{entity.name} cannot afford to pay off a loan" if entity.cash < loan.amount

          entity.spend(loan.amount, @bank)
          entity.loans.delete(loan)
          @loans << loan
          @log << "#{entity.name} pays off a loan of #{format_currency(loan.amount)}"
        end

        # Every pending token in 1887 is a home token or a merged minor's
        # replacement token, neither of which needs a route connection.
        def pending_home_tokeners
          @corporations.map(&:id)
        end

        # Minor 12 starts in whichever Seattle & Ballard city its owner picks
        def home_token_locations(corporation)
          [hex_by_id(self.class::MINOR_12_HOME_HEX)] if corporation.id == self.class::MINOR_12_ID
        end

        # The three final ORs only run trains and industries: no track, tokens,
        # train purchases or loans.
        def final_operating_round(round_num)
          Engine::Round::Operating.new(self, [
            G1887::Step::Track, # inactive, but provides the round state Dividend reads
            G1822::Step::Route,
            G1887::Step::Dividend,
          ], round_num: round_num)
        end

        def must_buy_train?(entity)
          # Every company, industries included, must end the last OR with a train
          return entity.trains.empty? && !depot.depot_trains.empty? if last_operating_round?
          return false if industry?(entity)

          super
        end

        # Industries have no tokens; their track connects from their home tile.
        def graph_for_entity(entity)
          return super unless industry?(entity)

          @industry_graph ||= Graph.new(self, home_as_token: true)
        end

        def clear_graph_for_entity(entity)
          super
          @graph.clear
          @industry_graph&.clear
        end

        def clear_graph
          super
          @industry_graph&.clear
        end

        # Only an industry may upgrade its own home tile, and it may jump
        # straight to the current phase's color.
        # Train companies may only lay the industry town tiles, and only on the
        # home of an industry that is not in the game.
        def upgrades_to?(from, to, special = false, selected_company: nil)
          return super unless self.class::INDUSTRY_HOMES.include?(from.hex&.id)
          return self.class::INDUSTRY_TOWN_TILES.include?(to.name) && super if unopened_industry_hex?(from.hex)
          return false if !@upgrading_industry_home || self.class::INDUSTRY_TOWN_TILES.include?(to.name)

          colors = %i[white yellow green brown gray]
          to.label.to_s == from.label.to_s && colors.index(to.color).to_i > colors.index(from.color).to_i
        end

        def unopened_industry_hex?(hex)
          unopened_industries.any? { |i| i.coordinates == hex.id }
        end

        def industry_home_tile(entity)
          hex_by_id(entity.coordinates).tile
        end

        def industry_target_color
          %i[brown green yellow].find { |c| @phase.tiles.include?(c) }
        end

        # The phase color industries had to reach at this turn's track step
        def industry_track_color
          @industry_track_color || industry_target_color
        end

        # Colors the home tile must go through to reach the current phase
        def industry_upgrade_colors(entity, target = industry_target_color)
          colors = self.class::INDUSTRY_TILE_COLORS
          current = colors.index(industry_home_tile(entity).color)
          return [] unless current # gray: resort, winery or state park

          colors[(current + 1)..colors.index(target)] || []
        end

        def industry_home_upgrade_cost(entity, target = industry_target_color)
          industry_upgrade_colors(entity, target).sum { |c| self.class::INDUSTRY_UPGRADE_COST[c] }
        end

        def industry_in_phase?(entity)
          industry_upgrade_colors(entity).empty?
        end

        def must_upgrade_industry_home?(entity)
          cost = industry_home_upgrade_cost(entity)
          cost.positive? && entity.cash >= cost
        end

        # Tiles `payer` may lay on `industry`'s home: the current phase's
        # industry tile if it is behind and affordable, and (for a major) a
        # winery or resort instead.
        def industry_home_tiles(industry, payer = industry)
          tiles = []
          home = industry_home_tile(industry)
          cost = industry_home_upgrade_cost(industry)
          if cost.positive? && payer.cash >= cost
            label = home.label.to_s
            tiles.concat(industry_tiles.select { |t| t.color == industry_target_color && t.label.to_s == label }.uniq(&:name))
          end
          if payer.corporation? && payer.type == :major && home.color != :gray &&
             (special = winery_or_resort_tile(industry)) && payer.cash >= winery_resort_cost(payer)
            tiles << special
          end
          tiles
        end

        def industry_tiles
          @tiles.reject { |t| self.class::INDUSTRY_TOWN_TILES.include?(t.name) }
        end

        def winery_resort_cost(entity)
          grant = entity.companies.any? { |c| c.id == self.class::COMPANY_TOURISM_GRANT }
          self.class::WINERY_RESORT_COST - (grant ? self.class::TOURISM_GRANT_DISCOUNT : 0)
        end

        def used_tourism_grant(entity)
          grant = entity.companies.find { |c| c.id == self.class::COMPANY_TOURISM_GRANT }
          return unless grant

          @log << "#{entity.name} uses #{grant.name} (#{format_currency(self.class::TOURISM_GRANT_DISCOUNT)} discount)"
          grant.close!
        end

        def industry_tile_bonus(entity, tile, yellow: tile.color == :yellow)
          return if !yellow || !entity.corporation?

          mills = mills_owned(entity)
          return if mills.zero?

          president = entity.owner
          bonus = self.class::LUMBER_YELLOW_TILE_BONUS * mills
          @bank.spend(bonus, president)
          @log << "#{president.name} receives #{format_currency(bonus)} for #{entity.name} laying a yellow tile "\
                  "(#{mills} lumber mill#{'s' if mills > 1})"
        end

        # Lays the current phase's industry tile on the home hex (already paid for)
        def lay_industry_home_upgrade!(entity, target = industry_target_color)
          hex = hex_by_id(entity.coordinates)
          old_tile = hex.tile
          label = old_tile.label.to_s
          tile = industry_tiles.find { |t| t.color == target && t.label.to_s == label }
          rotation = (0..5).find do |r|
            tile.rotate!(r)
            (old_tile.exits - tile.exits).empty?
          end
          tile.rotate!(rotation)
          update_tile_lists(tile, old_tile)
          hex.lay(tile)
          clear_graph_for_entity(entity)
        end

        def ferry?(node)
          node&.city? && self.class::FERRY_HEXES.include?(node.hex.id)
        end

        def industry_stop?(node)
          node&.town? && self.class::INDUSTRY_HOMES.include?(node.hex.id)
        end

        def d_train?(train)
          train.name.include?('D')
        end

        # Ferries are free stops: they don't count towards a train's length.
        # With Ecotourism, so are parks for one of the major's trains.
        def check_distance(route, visits)
          eco = ecotourism_route?(route)
          super(route, visits.reject { |v| ferry?(v) || (eco && park?(v)) })
        end

        # A route without a token may still reach one if extended, but a route
        # that is already too long never becomes legal: say so, so the
        # auto-router stops extending it. Majors' graphs include their
        # industries' track, which has no tokens to cut those walks short.
        def check_route_token(route, token)
          return super if token

          check_distance(route, route.visited_stops)
          super
        end

        def park?(node)
          self.class::NATIONAL_PARK_HEXES.include?(node.hex.id) ||
            self.class::STATE_PARK_TILES.value?(node.hex.tile.name)
        end

        # The first of the major's routes that visits a park
        def ecotourism_route?(route)
          corporation = route.corporation
          return false unless corporation.companies.any? { |c| c.id == self.class::COMPANY_ECOTOURISM }

          routes = route.routes.empty? ? [route] : route.routes
          routes.find { |r| r.visited_stops.any? { |s| park?(s) } } == route
        end

        # Only a major with a token on a ferry may run across it, and a route
        # may not end on a ferry.
        def check_other(route)
          super
          visits = route.visited_stops
          ferries = visits.select { |v| ferry?(v) }
          return if ferries.empty?

          # No longer route can fix these, so raise RouteTooLong: it stops the
          # auto-router extending the route
          corporation = route.corporation
          raise RouteTooLong, 'Only majors may run ferries' unless corporation.type == :major
          if ferries.any? { |f| !f.tokened_by?(corporation) }
            raise RouteTooLong, "#{corporation.name} needs a token on a ferry to run across it"
          end
          return if !ferry?(visits.first) && !ferry?(visits.last)

          # Too long already: let the auto-router stop extending it
          check_distance(route, visits)
          raise GameError, 'A route cannot end on a ferry'
        end

        def destination_hexes(corporation)
          [corporation.destination_coordinates, self.class::SECOND_DESTINATIONS[corporation.id]].compact
        end

        def setup_destinations
          super
          self.class::SECOND_DESTINATIONS.each do |id, hex_id|
            corporation = corporation_by_id(id)
            hex = hex_by_id(hex_id)
            corporation.add_ability(Ability::Base.new(type: 'base',
                                                      description: "Destination: #{hex.location_name} (#{hex.name})"))
            corporation.tokens << Engine::Token.new(corporation, logo: "#{corporation.destination_icon}.svg",
                                                                 simple_logo: "#{corporation.destination_icon}.svg",
                                                                 type: :destination)
            hex.tile.icons << Part::Icon.new(corporation.destination_icon.to_s, "#{id}_destination", owner: corporation)
          end
        end

        # Each destination token doubles its city on one route a turn (1822
        # allows only one bonus a turn; CPS has two destinations).
        def destination_bonus(_routes)
          nil
        end

        def destination_bonuses(routes)
          entity = routes.first&.train&.owner
          return {} if !entity&.corporation? || entity.type != :major

          home = entity.tokens.first
          bonuses = Hash.new(0)
          entity.tokens.select { |t| t.used && t.type == :destination }.each do |token|
            values = routes.map do |route|
              cities = route.visited_stops.select(&:city?)
              next if cities.none? { |c| c.tokens.include?(home) } || cities.none? { |c| c.tokens.include?(token) }

              [route, token.city.route_revenue(route.phase, route.train)]
            end
            best = values.compact.max_by(&:last)
            bonuses[best.first] += best.last if best
          end
          bonuses
        end

        def revenue_str(route)
          bonus = destination_bonuses(route.routes)[route]
          bonus.positive? ? "#{super} (#{format_currency(bonus)})" : super
        end

        def revenue_for(route, stops)
          revenue = super + destination_bonuses(route.routes)[route]
          # D trains double every industry on the route
          if d_train?(route.train)
            revenue += stops.select { |s| industry_stop?(s) }.sum { |s| s.route_revenue(route.phase, route.train) }
          end
          revenue + grand_coulee_bonus(route, stops) + penitentiary_bonus(stops) + ecotourism_bonus(route, stops)
        end

        def penitentiary_bonus(stops)
          return 0 unless @penitentiary_hex

          stops.any? { |s| s.hex.id == @penitentiary_hex } ? self.class::PENITENTIARY_BONUS : 0
        end

        # The Ecotourism major's marker adds $20 to its national park
        def ecotourism_bonus(route, stops)
          corporation = route.corporation
          return 0 unless corporation.companies.any? { |c| c.id == self.class::COMPANY_ECOTOURISM }

          parks = stops.select do |s|
            self.class::NATIONAL_PARK_HEXES.include?(s.hex.id) && s.city? && s.tokened_by?(corporation)
          end
          parks.empty? ? 0 : self.class::ECOTOURISM_BONUS
        end

        # Grand Coulee is worth $20 for each power bolt on the train's route
        def grand_coulee_bonus(route, stops)
          return 0 unless stops.any? { |s| s.hex.id == self.class::GRAND_COULEE_HEX }
          return 0 if train_type(route.train) == :etrain && !stops.find { |s| s.hex.id == self.class::GRAND_COULEE_HEX }
                                                                   .tokened_by?(route.corporation)

          bolts = stops.map { |s| s.hex.id }.uniq.sum { |hex_id| self.class::BOLTS[hex_id] || 0 }
          bolts * self.class::GRAND_COULEE_BOLT_VALUE
        end

        # In phase: $20 for the industry plus the first city reached along any
        # track leaving the industry, with no other stop in between.
        def industry_revenue(entity)
          return 0 unless industry_in_phase?(entity)

          bonus = industries_of(entity.owner).empty? ? logging_railcar_bonus(entity) : 0
          home = hex_by_id(entity.coordinates)
          town = home.tile.towns.first
          city_value = town ? first_cities_from(home, town).map { |c| phase_revenue(c) }.max.to_i : 0
          self.class::INDUSTRY_BASE_REVENUE + city_value + bonus
        end

        def phase_revenue(node)
          @phase.tiles.reverse_each { |color| return node.revenue[color] if node.revenue[color] }
          0
        end

        def first_cities_from(hex, node)
          cities = []
          visited = {}
          queue = node.paths.flat_map { |p| p.exits.map { |e| [hex, e] } }
          until queue.empty?
            from_hex, edge = queue.shift
            next if visited[[from_hex, edge]]

            visited[[from_hex, edge]] = true
            neighbor = from_hex.neighbors[edge]
            next unless neighbor

            entry = from_hex.invert(edge)
            neighbor.tile.paths.select { |p| p.exits.include?(entry) }.each do |path|
              if (stop = path.nodes.first)
                cities << stop if stop.city? && neighbor.tile.color != :blue
              else
                (path.exits - [entry]).each { |e| queue << [neighbor, e] }
              end
            end
          end
          cities
        end

        # --- Majors owning industries ---

        def major_industries
          @major_industries ||= Hash.new { |h, k| h[k] = [] }
        end

        def industries_of(entity)
          return [] if !entity&.corporation? || entity.type != :major

          major_industries[entity.id]
        end

        # The industry whose home tile `hex` is, if `entity` may work on it
        def industry_at(entity, hex)
          return nil unless hex
          return entity if industry?(entity) && entity.coordinates == hex.id

          industries_of(entity).find { |i| i.coordinates == hex.id }
        end

        def available_major_tokens(entity)
          entity.tokens.count { |t| !t.used && t.type == :normal }
        end

        # 1822 exchange tokens become "use one of the major's own tokens"
        def remove_exchange_token(entity)
          token = entity.tokens.reverse.find { |t| !t.used && t.type == :normal }
          entity.tokens.delete(token) if token
        end

        def move_exchange_token(_entity); end

        def exchange_tokens(entity)
          available_major_tokens(entity)
        end

        def acquire_industry(major, industry)
          major_industries[major.id] << industry
          transferred = industry.loans.size
          major.loans.concat(industry.loans)
          industry.loans.clear
          "the #{industry.name} industry marker#{" and #{transferred} loan#{'s' if transferred > 1}" if transferred.positive?}"
        end

        def winery?(industry)
          industry_home_tile(industry).name == self.class::WINERY_TILE
        end

        def resort?(industry)
          industry_home_tile(industry).name == self.class::RESORT_TILE
        end

        def winery_or_resort_tile(industry)
          name = lumber?(industry) ? self.class::RESORT_TILE : self.class::WINERY_TILE
          @tiles.find { |t| t.name == name }
        end

        def logging_railcar_bonus(entity)
          return 0 unless entity.companies.any? { |c| c.id == self.class::COMPANY_LOGGING_RAILCAR }

          mills = industry?(entity) ? [entity] : industries_of(entity)
          mills.any? { |i| lumber?(i) && industry_in_phase?(i) } ? self.class::LOGGING_RAILCAR_BONUS : 0
        end

        # Revenue a major earns from its in-phase industries
        def major_industry_revenue(major)
          logging_railcar_bonus(major) + industries_of(major).sum do |industry|
            next 0 unless industry_in_phase?(industry)
            next winery_revenue(major, industry) if winery?(industry)

            industry_revenue(industry)
          end
        end

        # A winery earns $20 plus every city tokened by its major that it can
        # reach and that is next to water.
        def winery_revenue(major, industry)
          graph = graph_for_entity(industry)
          cities = graph.connected_nodes(industry).keys.select do |node|
            node.city? && !ferry?(node) && node.tokened_by?(major) && water_adjacent?(node.hex)
          end
          self.class::INDUSTRY_BASE_REVENUE + cities.sum { |c| phase_revenue(c) }
        end

        def pay_resort_bonus(major)
          resorts = industries_of(major).count { |i| resort?(i) }
          return if resorts.zero?

          bonus = self.class::RESORT_PRESIDENT_BONUS * resorts
          @bank.spend(bonus, major.owner)
          @log << "#{major.owner.name} receives #{format_currency(bonus)} from #{major.name}'s "\
                  "resort#{'s' if resorts > 1}"
        end

        def water_adjacent?(hex)
          hex.all_neighbors.values.any? { |n| n.tile.color == :blue } ||
            hex.tile.borders.any? { |b| b.type == :water }
        end

        def mills_owned(entity)
          return (lumber?(entity) ? 1 : 0) if industry?(entity)

          industries_of(entity).count { |i| lumber?(i) }
        end

        def orchards_owned(entity)
          return (orchard?(entity) ? 1 : 0) if industry?(entity)

          industries_of(entity).count { |i| orchard?(i) }
        end

        def industry?(entity)
          entity&.corporation? && self.class::INDUSTRY_IDS.include?(entity.id)
        end

        def lumber?(entity)
          industry?(entity) && INDUSTRIES.find { |id, *| id == entity.id }[2] == :lumber
        end

        def orchard?(entity)
          industry?(entity) && INDUSTRIES.find { |id, *| id == entity.id }[2] == :orchard
        end

        # The winner pays the bid to the bank; the industry is parred at $30 and
        # starts with $60 in its treasury.
        def float_industry(company, player, price)
          industry = find_corporation(company)
          share_price = @stock_market.market.first.find { |sp| sp&.price == self.class::INDUSTRY_PAR_PRICE }
          par_corporation(industry, share_price)
          @share_pool.buy_shares(player, industry.shares.first.to_bundle, allow_president_change: true)
          # Buying the certificate paid its price into the treasury; route that
          # to the bank too, so the player pays exactly the bid.
          paid = industry.cash
          industry.spend(paid, @bank) if paid.positive?
          player.spend(price - paid, @bank) if price > paid
          @bank.spend(self.class::INDUSTRY_FLOAT_CASH, industry)
          company.close!
          @companies.delete(company)
          @log << "#{player.name} wins #{industry.name} for #{format_currency(price)}; "\
                  "#{industry.name} starts with #{format_currency(self.class::INDUSTRY_FLOAT_CASH)}"
        end

        def unopened_industries
          @unopened_industries ||= []
        end

        def remove_industry(company, auctioned: true)
          # Also called from setup_preround, before the id lookup cache exists
          industry = @corporations.find { |c| c.id == company.id[1..] }
          company.close!
          @companies.delete(company)
          @corporations.delete(industry)
          @hexes.find { |h| h.id == industry.coordinates }&.tile&.remove_reservation!(industry)
          unopened_industries << industry
          @log << "#{industry.name} is not in this game" unless auctioned
        end

        def minor_float_share_price(bid)
          return @stock_market.par_prices.find { |pp| pp.price == self.class::MINOR_START_PAR_PRICE } if phase.name.to_i < 3

          super
        end

        def starting_companies
          self.class::STARTING_COMPANIES
        end

        # Yellow Seattle has separate Seattle and Ballard cities which merge
        # into a single city from green.
        def upgrade_ignore_num_cities(from)
          from.color == :yellow && from.label.to_s == 'S'
        end

        PRIVATES_IN_GAME = 12
        PRIVATE_MIN_BID = 20

        # Minors, concessions and privates are each shuffled into public stacks;
        # unlike 1822 nothing is fixed into the first bidbox. Five privates are
        # discarded unseen.
        attr_reader :auction_industries

        # Six random industries go up for auction before the first stock
        # round; the other four leave the game. This runs before init_round.
        def setup_preround
          industries = @companies.select { |c| c.id[0] == self.class::COMPANY_INDUSTRY_PREFIX }.sort_by { rand }
          @auction_industries = industries.first(self.class::INDUSTRIES_IN_AUCTION)
          industries.drop(self.class::INDUSTRIES_IN_AUCTION).each { |c| remove_industry(c, auctioned: false) }
        end

        def setup_companies
          @companies.sort_by! { rand }
          rest = @companies.reject { |c| c.id[0] == self.class::COMPANY_INDUSTRY_PREFIX }
          minors, rest = rest.partition { |c| c.id[0] == self.class::COMPANY_MINOR_PREFIX }
          concessions, privates = rest.partition { |c| c.id[0] == self.class::COMPANY_CONCESSION_PREFIX }
          privates.pop(privates.size - self.class::PRIVATES_IN_GAME).each(&:close!)

          @companies.clear
          @companies.concat(minors, concessions, privates, @auction_industries)
          @companies.each do |c|
            c.min_price = c.id[0] == self.class::COMPANY_PRIVATE_PREFIX ? self.class::PRIVATE_MIN_BID : c.value
            c.max_price = 10_000
          end
          @company_trains = {
            'P1' => find_and_remove_train_by_id('4DP-0', buyable: false),
            'P2' => find_and_remove_train_by_id('2DP-0', buyable: false),
          }
        end
      end
    end
  end
end
