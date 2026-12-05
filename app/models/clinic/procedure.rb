# frozen_string_literal: true

module Clinic
  class Procedure < ApplicationRecord
    self.table_name = 'clinic_procedures'

    belongs_to :account
    validates :name, presence: true, length: { maximum: 120 }
    validates :duration_minutes, numericality: { only_integer: true, greater_than_or_equal_to: 5,
                                                 less_than_or_equal_to: 480 }
    validates :price_cents, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 9_999_999_999 }
  end
end
