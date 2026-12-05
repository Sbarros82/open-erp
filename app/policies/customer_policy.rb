# frozen_string_literal: true

class CustomerPolicy < ApplicationPolicy
  def destroy?
    user.workspace_owner? && super
  end

  private

  def bling_feature_flag?
    return super unless user.team_membership

    user.workspace_access?(:education) || user.workspace_access?(:clinic)
  end
end
