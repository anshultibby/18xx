# frozen_string_literal: true

require_relative '../../g_1822/step/acquire_company'

module Engine
  module Game
    module G1887
      module Step
        class AcquireCompany < G1822::Step::AcquireCompany
          # 1822's reminder about privates counting against the certificate
          # limit doesn't apply: 1887 privates don't count.
          def help
            nil
          end
        end
      end
    end
  end
end
