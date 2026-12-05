# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  company_name           :string
#  cpf_cnpj               :string
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  first_name             :string
#  last_name              :string
#  phone                  :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable
  has_one :account
  has_one :team_membership, inverse_of: :user
  attribute :invited_team_member, :boolean, default: false
  before_validation :set_account, on: :create, unless: :invited_team_member?

  def workspace_account
    team_membership ? (Account.find(team_membership.account_id) unless team_membership.revoked_at?) : account
  end

  def workspace_owner?
    team_membership.nil? && account.present?
  end

  def workspace_access?(area)
    company = workspace_account
    return false unless company
    return false unless TeamMembership.area_enabled?(company, area)

    workspace_owner? || TeamMembership::PROFILES.dig(team_membership&.role, :area) == area
  end

  def active_for_authentication?
    super && !team_membership&.revoked_at?
  end

  def inactive_message
    team_membership&.revoked_at? ? :inactive : super
  end

  def set_account
    build_account(company_name: company_name) unless account
  end

  def send_devise_notification(notification, *args)
    devise_mailer.send(notification, self, *args).deliver_later
  end
end
