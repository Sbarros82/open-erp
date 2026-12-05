# frozen_string_literal: true

module Education
  class PilotController < ApplicationController
    before_action :require_education

    def index
      prepare_dashboard
    end

    def create_cohort
      @cohort = cohorts.new(params.require(:cohort).permit(:course_name, :name, :starts_on, :capacity))
      if @cohort.save
        redirect_to education_path, notice: 'Turma cadastrada.', status: :see_other
      else
        render_dashboard
      end
    end

    def create_enrollment
      details = params.require(:enrollment).permit(:cohort_id, :customer_id, :amount, :installments, :first_due_on)
      cohort = cohorts.find_by(id: details[:cohort_id])
      customer = customers.find_by(id: details[:customer_id])
      @enrollment = enrollments.new(cohort: cohort, customer: customer, installments: details[:installments],
                                    first_due_on: details[:first_due_on], total_cents: parse_cents(details[:amount]))
      @amount = details[:amount]
      if @enrollment.save
        redirect_to education_path, notice: 'Matrícula salva como rascunho.', status: :see_other
      else
        render_dashboard
      end
    rescue ActiveRecord::RecordNotUnique
      redirect_to education_path, alert: 'O aluno já tem matrícula nesta turma.', status: :see_other
    end

    def confirm
      enrollments.find(params[:id]).confirm!
      redirect_to education_path, notice: 'Matrícula confirmada. Confira as parcelas no Financeiro.', status: :see_other
    rescue Enrollment::CapacityReached => e
      redirect_to education_path, alert: e.message, status: :see_other
    rescue ActiveRecord::RecordInvalid => e
      redirect_to education_path, alert: e.record.errors.full_messages.to_sentence, status: :see_other
    end

    private

    def require_education
      raise ActiveRecord::RecordNotFound unless current_user.account&.education_enabled?
    end

    def cohorts
      Cohort.where(account_id: current_user.account.id)
    end

    def enrollments
      Enrollment.where(account_id: current_user.account.id)
    end

    def customers
      Customer.where(account_id: current_user.account.id)
    end

    def prepare_dashboard
      @cohort ||= Cohort.new
      @enrollment ||= Enrollment.new(installments: 1, first_due_on: Date.current)
      @cohorts = cohorts.order(:course_name, :name)
      @customers = customers.order(:name)
      @enrollments = enrollments.includes(:customer, :cohort).order(id: :desc)
    end

    def render_dashboard
      prepare_dashboard
      render :index, status: :unprocessable_entity
    end

    def parse_cents(raw)
      text = raw.to_s.strip
      return unless text.match?(/\A[0-9]{1,8}(?:[.,][0-9]{1,2})?\z/)

      (BigDecimal(text.tr(',', '.')) * 100).to_i
    end
  end
end
