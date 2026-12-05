# frozen_string_literal: true

class CreateTeamMemberships < ActiveRecord::Migration[7.2]
  def change
    create_table :team_memberships do |t|
      t.references :account, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.string :role, null: false
      t.datetime :revoked_at
      t.timestamps
    end
    add_check_constraint :team_memberships, "role IN ('secretary', 'reception', 'finance')",
                         name: 'team_memberships_valid_role'
  end
end
