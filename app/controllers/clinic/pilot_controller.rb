# frozen_string_literal: true

module Clinic
  class PilotController < ApplicationController
    protect_from_forgery with: :exception

    before_action :require_clinic

    def index
      prepare_dashboard
    end

    def create_professional
      @professional = professionals.new(params.require(:professional).permit(:name))
      if @professional.save
        redirect_to clinic_path(day: selected_day), notice: 'Profissional cadastrado.', status: :see_other
      else
        render_dashboard
      end
    end

    def create_procedure
      details = params.require(:procedure).permit(:name, :duration_minutes, :amount)
      @amount = details[:amount]
      @procedure = procedures.new(name: details[:name], duration_minutes: details[:duration_minutes],
                                  price_cents: Finance::Money.parse_cents(@amount))
      if @procedure.save
        redirect_to clinic_path(day: selected_day), notice: 'Procedimento cadastrado.', status: :see_other
      else
        render_dashboard
      end
    end

    def create_appointment
      details = params.require(:appointment).permit(:professional_id, :procedure_id, :customer_id, :starts_at)
      starts_at = parse_local_time(details[:starts_at])
      @appointment = appointments.new(starts_at: starts_at,
                                      professional: professionals.find_by(id: details[:professional_id]),
                                      procedure: procedures.find_by(id: details[:procedure_id]),
                                      customer: customers.find_by(id: details[:customer_id]))
      if @appointment.save
        redirect_to clinic_path(day: @appointment.starts_at.to_date), notice: 'Atendimento agendado.', status: :see_other
      else
        render_dashboard
      end
    end

    def complete
      appointment = appointments.find(params[:id])
      appointment.complete!
      redirect_to clinic_path(day: appointment.starts_at.to_date),
                  notice: 'Atendimento concluído. Cobrança criada no Financeiro.', status: :see_other
    rescue Appointment::InvalidTransition => e
      redirect_to clinic_path(day: appointment.starts_at.to_date), alert: e.message, status: :see_other
    end

    def cancel
      appointment = appointments.find(params[:id])
      appointment.cancel!
      redirect_to clinic_path(day: appointment.starts_at.to_date), notice: 'Agendamento cancelado.', status: :see_other
    rescue Appointment::InvalidTransition => e
      redirect_to clinic_path(day: appointment.starts_at.to_date), alert: e.message, status: :see_other
    end

    private

    def require_clinic
      raise ActiveRecord::RecordNotFound unless current_user.workspace_account&.clinic_enabled?
    end

    def professionals
      Professional.where(account_id: current_user.workspace_account.id)
    end

    def procedures
      Procedure.where(account_id: current_user.workspace_account.id)
    end

    def appointments
      Appointment.where(account_id: current_user.workspace_account.id)
    end

    def customers
      Customer.where(account_id: current_user.workspace_account.id)
    end

    def selected_day
      return Date.current unless params[:day].is_a?(String) && params[:day].match?(/\A\d{4}-\d{2}-\d{2}\z/)

      Date.iso8601(params[:day])
    rescue ArgumentError
      Date.current
    end

    def parse_local_time(value)
      return unless value.to_s.match?(/\A[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}\z/)

      Time.zone.strptime(value, '%Y-%m-%dT%H:%M')
    rescue ArgumentError
      nil
    end

    def prepare_dashboard
      @day = selected_day
      @professional ||= Professional.new
      @procedure ||= Procedure.new(duration_minutes: 30)
      @appointment ||= Appointment.new
      @professionals = professionals.order(:name, :id)
      @procedures = procedures.order(:name, :id)
      @customers = customers.order(:name, :id)
      @appointments = appointments.includes(:customer, :procedure, :professional)
                                  .where('starts_at < ? AND ends_at > ?', (@day + 1).beginning_of_day, @day.beginning_of_day)
                                  .order(:starts_at, :id)
    end

    def render_dashboard
      prepare_dashboard
      render :index, status: :unprocessable_entity
    end
  end
end
