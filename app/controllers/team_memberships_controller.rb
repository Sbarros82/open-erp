# frozen_string_literal: true

class TeamMembershipsController < ApplicationController
  protect_from_forgery with: :exception

  before_action :require_owner
  before_action :load_profiles, only: %i[new review create]
  before_action :load_membership, only: %i[resend revoke]

  def index
    @memberships = memberships.includes(:user).order(created_at: :desc)
  end

  def new
    @details = {}
  end

  def review
    @details = params.require(:access).permit(:first_name, :email, :role).to_h
    @details['first_name'] = @details['first_name'].to_s.strip
    @details['email'] = @details['email'].to_s.strip.downcase
    return invalid_review unless valid_details?

    @profile = @profiles.fetch(@details['role'])
    @review_token = verifier.generate(@details, expires_in: 15.minutes, purpose: review_purpose)
  end

  def create
    @details = verifier.verified(params[:review_token].to_s, purpose: review_purpose)
    return redirect_to new_team_membership_path, alert: 'Revise os dados antes de liberar o acesso.', status: :see_other unless @details
    return invalid_review unless valid_details?

    password = SecureRandom.base58(40)
    User.transaction do
      collaborator = User.create!(email: @details['email'], first_name: @details['first_name'],
                                  password: password, invited_team_member: true)
      @membership = memberships.create!(user: collaborator, role: @details['role'], created_by: current_user)
    end
    send_invitation
  rescue ActiveRecord::RecordInvalid, ActiveRecord::RecordNotUnique
    invalid_review
  end

  def resend
    send_invitation
  end

  def revoke
    @membership.with_lock do
      unless @membership.revoked_at?
        @membership.update!(revoked_at: Time.current)
        @membership.user.update_columns(reset_password_token: nil, reset_password_sent_at: nil, remember_created_at: nil)
      end
    end
    redirect_to team_memberships_path, notice: 'Acesso revogado.', status: :see_other
  end

  private

  def require_owner
    head :forbidden unless workspace_owner?
  end

  def memberships
    workspace_account.team_memberships
  end

  def load_membership
    @membership = memberships.find(params[:id])
  end

  def load_profiles
    @profiles = TeamMembership.available_profiles(workspace_account)
  end

  def valid_details?
    @details['first_name'].present? && @details['first_name'].length <= 80 &&
      @details['email'].length <= 254 && Devise.email_regexp.match?(@details['email']) &&
      @profiles.key?(@details['role'])
  end

  def invalid_review
    flash.now[:alert] = 'Confira o nome, o e-mail e o perfil. Use um e-mail que ainda não esteja cadastrado no ERP.'
    render :new, status: :unprocessable_entity
  end

  def verifier
    Rails.application.message_verifier(:team_access_review)
  end

  def review_purpose
    "team-access:#{workspace_account.id}:#{current_user.id}"
  end

  def send_invitation
    sent = @membership.with_lock do
      next false if @membership.revoked_at?
      @membership.user.send_reset_password_instructions
      true
    end
    if sent
      redirect_to team_memberships_path, notice: 'Envio das instruções para definir a senha solicitado.', status: :see_other
    else
      redirect_to team_memberships_path, alert: 'Não é possível reenviar instruções para um acesso revogado.', status: :see_other
    end
  rescue ActiveJob::EnqueueError
    redirect_to team_memberships_path, alert: 'Acesso cadastrado, mas o e-mail não entrou na fila. Tente reenviar.', status: :see_other
  end
end
