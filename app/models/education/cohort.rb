# frozen_string_literal: true

module Education
  class Cohort < ApplicationRecord
    self.table_name = 'education_cohorts'

    belongs_to :account
    validates :course_name, :name, length: { minimum: 1, maximum: 120 }
    validates :capacity, numericality: { only_integer: true, greater_than: 0, less_than_or_equal_to: 10_000 }
  end
end
