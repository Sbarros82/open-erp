# frozen_string_literal: true

module Finance
  # Calendario contabil: cada mes pode ser fechado. Mes fechado nao aceita lancamentos
  # nem estornos com data dentro dele (reabrir exige acao explicita).
  class AccountingPeriod < ApplicationRecord
    acts_as_tenant :account

    belongs_to :closed_by, class_name: 'User', optional: true

    validates :year, numericality: { only_integer: true, greater_than: 2000 }
    validates :month, inclusion: { in: 1..12 }
    validates :month, uniqueness: { scope: %i[account_id year] }

    scope :ordered, -> { order(year: :desc, month: :desc) }

    def self.for_date(date)
      find_or_initialize_by(year: date.year, month: date.month)
    end

    def self.closed_on?(date)
      where(year: date.year, month: date.month, closed: true).exists?
    end

    def label
      I18n.l(Date.new(year, month, 1), format: '%B/%Y').capitalize
    end

    def close!(user)
      update!(closed: true, closed_at: Time.current, closed_by: user)
    end

    def reopen!
      update!(closed: false, closed_at: nil, closed_by: nil)
    end
  end
end
