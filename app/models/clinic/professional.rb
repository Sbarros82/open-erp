# frozen_string_literal: true

module Clinic
  class Professional < ApplicationRecord
    self.table_name = 'clinic_professionals'

    belongs_to :account
    validates :name, presence: true, length: { maximum: 120 }
  end
end
