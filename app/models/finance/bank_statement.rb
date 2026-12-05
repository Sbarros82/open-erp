# frozen_string_literal: true

module Finance
  # Um arquivo OFX importado.
  class BankStatement < ApplicationRecord
    acts_as_tenant :account

    belongs_to :bank_account, class_name: 'Finance::BankAccount'
    belongs_to :imported_by, class_name: 'User'
    has_many :lines, class_name: 'Finance::StatementLine', dependent: :restrict_with_error

    validates :file_name, presence: true
  end
end
