# frozen_string_literal: true

module Finance
  # Centro de custo (ex.: Procedimentos, Estética, Administrativo).
  class CostCenter < ApplicationRecord
    acts_as_tenant :account

    has_many :journal_lines, class_name: 'Finance::JournalLine', dependent: :restrict_with_error

    validates :code, :name, presence: true
    validates :code, uniqueness: { scope: :account_id }

    scope :ordered, -> { order(:code) }
    scope :active, -> { where(active: true) }

    def label
      "#{code} - #{name}"
    end
  end
end
