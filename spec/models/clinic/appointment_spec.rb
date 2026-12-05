# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Clinic::Appointment do
  let(:account) { create(:user).account }
  let(:customer) do
    Customer.create!(account: account, name: 'Cliente fictício', email: 'horario@example.test',
                     phone: '82911110000', cellphone: '82911110000')
  end
  let(:professional) { Clinic::Professional.create!(account: account, name: 'Profissional fictício') }
  let(:procedure) do
    Clinic::Procedure.create!(account: account, name: 'Procedimento fictício', duration_minutes: 30, price_cents: 15_000)
  end

  def appointment_at(time)
    described_class.new(account: account, professional: professional, procedure: procedure,
                        customer: customer, starts_at: time)
  end

  it 'bloqueia sobreposição, mas permite horários consecutivos e libera cancelados' do
    start = 1.day.from_now.change(hour: 10)
    booked = appointment_at(start)
    booked.save!
    expect(appointment_at(start + 15.minutes).save).to be(false)
    expect(appointment_at(start + 30.minutes).save).to be(true)

    booked.cancel!
    expect(appointment_at(start).save).to be(true)
    expect { booked.complete! }.to raise_error(described_class::InvalidTransition)
    expect(Finance::Receivable.where(account: account, source_key: booked.source_key)).to be_empty
  end

  it 'não gera cobrança para atendimento que ainda não começou' do
    future = appointment_at(2.days.from_now)
    future.save!
    expect { future.complete! }.to raise_error(described_class::InvalidTransition)
    expect(future.reload.completed_at).to be_nil
    expect(Finance::Receivable.where(account: account, source_key: future.source_key)).to be_empty
  end
end
