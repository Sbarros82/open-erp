# frozen_string_literal: true

class ApplicationController < ActionController::Base
  include Pundit::Authorization
  include ForgeryProtection
  include SetPlatform
  before_action :authenticate_user!
  before_action :set_locale_from_cookie # Keeps the system with the same translation selected before by user.
  set_current_tenant_through_filter
  before_action :set_current_account
  before_action :restrict_team_member
  helper_method :workspace_owner?, :workspace_access?, :workspace_account
  before_action :configure_permitted_parameters, if: :devise_controller?
  layout :layout_by_resource

  rescue_from Pundit::NotAuthorizedError, with: :current_account_not_authorized

  def set_current_account
    return if current_user.blank?

    set_current_tenant(workspace_account)
  end

  protected

  def configure_permitted_parameters
    added_attrs = %i[company_name first_name cpf_cnpj phone last_name email password password_confirmation]
    devise_parameter_sanitizer.permit :sign_up, keys: added_attrs
    devise_parameter_sanitizer.permit :account_update, keys: added_attrs
  end

  private

  def workspace_account
    current_user&.workspace_account
  end

  def workspace_owner?
    current_user&.workspace_owner?
  end

  def workspace_access?(area)
    current_user&.workspace_access?(area)
  end

  # The legacy ERP and integrations are not shared by default.
  def restrict_team_member
    return unless current_user&.team_membership
    return head :forbidden unless workspace_account
    return if devise_controller? && %w[devise/sessions devise/passwords].include?(controller_path)

    allowed = case controller_path
              when 'team/home', 'locales' then true
              when 'education/pilot' then workspace_access?(:education)
              when 'clinic/pilot' then workspace_access?(:clinic) && %w[index create_appointment complete cancel].include?(action_name)
              when 'finance/cash_entries', 'finance/payables', 'finance/receivables', 'finance/reconciliations' then workspace_access?(:finance)
              when 'customers'
                (workspace_access?(:education) || workspace_access?(:clinic)) &&
                  %w[index new create show edit update].include?(action_name)
              when 'home' then action_name == 'index'
              else false
              end
    head :forbidden unless allowed
  end

  def current_account_not_authorized
    redirect_to products_path
  end

  def layout_by_resource
    if devise_controller?
      'auth'
    else
      'application'
    end
  end  

  def set_locale_from_cookie    
    I18n.locale = cookies[:locale]&.to_sym if cookies[:locale]
  end

end
