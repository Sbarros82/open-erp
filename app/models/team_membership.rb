# frozen_string_literal: true

class TeamMembership < ApplicationRecord
  PROFILES = {
    'secretary' => { label: 'Secretaria', area: :education,
                     description: 'Cadastra alunos e turmas, cria e confirma matrículas.' }.freeze,
    'reception' => { label: 'Recepção', area: :clinic,
                      description: 'Cadastra clientes, agenda, cancela e conclui atendimentos. Não altera preços ou procedimentos.' }.freeze,
    'finance' => { label: 'Financeiro', area: :finance,
                    description: 'Consulta contas a pagar e a receber e o caixa. Registra baixas e estornos.' }.freeze
  }.freeze

  belongs_to :account
  belongs_to :user, inverse_of: :team_membership
  belongs_to :created_by, class_name: 'User'

  validates :role, inclusion: { in: PROFILES.keys }
  validates :user_id, uniqueness: true
  validate :invited_by_owner
  validate :user_cannot_own_an_account

  def self.available_profiles(account)
    PROFILES.select { |_role, profile| area_enabled?(account, profile[:area]) }
  end

  def self.area_enabled?(account, area)
    case area
    when :education then account.education_enabled?
    when :clinic then account.clinic_enabled?
    when :finance then true
    else false
    end
  end

  private

  def invited_by_owner
    errors.add(:base, 'Somente o administrador da empresa pode conceder acesso.') unless account&.user_id == created_by_id
  end

  def user_cannot_own_an_account
    errors.add(:user, 'já administra uma empresa.') if user&.account
  end
end
