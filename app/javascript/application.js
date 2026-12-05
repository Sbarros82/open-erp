// This file is automatically compiled by Webpack, along with any other files
// present in this directory. You're encouraged to place your actual application logic in
// a relevant structure within app/javascript and only use these pack files to reference
// that code so it'll be compiled.

// Core libraries
import "@hotwired/turbo-rails";

require("./channels");
import "./controllers";

// Application
require("./app").start();

// jQuery (as a read only property so browser extensions can't clobber it)
const jquery = require("jquery");
window.$ = window.jQuery = jquery;

// App libraries
require("bootstrap");
require("jquery.nicescroll");

require("select2");
require("cleave.js");
require("waypoints/lib/noframework.waypoints");
require("waypoints/lib/shortcuts/infinite");
require("@nathanvda/cocoon");

window.iziToast = require("izitoast");

// Stisla
require("./vendors/stisla/stisla");
require("./vendors/stisla/scripts");

import flatpickr from "flatpickr";
import { Portuguese } from "flatpickr/dist/l10n/pt";
require('./chartjs/daily_revenue_chart');
require('./chartjs/quantity_revenue_chart');
require('./chartjs/canceled_revenue_chart');

flatpickr.localize(Portuguese); // default locale is now Portuguese

import Swal from "sweetalert2";

// Confirmações do Turbo (data-turbo-confirm) com SweetAlert2.
// Mostra a pergunta da própria tela, sem textos fixos de exclusão.
Turbo.setConfirmMethod((message) => {
  return Swal.fire({
    title: message,
    icon: "question",
    confirmButtonText: "Confirmar",
    confirmButtonColor: "#0875ef",
    cancelButtonText: "Cancelar",
    showCancelButton: true,
    reverseButtons: true,
  }).then((result) => result.isConfirmed);
});

document.addEventListener("turbo:load", () => {
  $("#list").select2();
  $(".select2-list").select2();
  flatpickr(".flatpick-input-date", {
    dateFormat: "d/m/Y",
    altInput: true,
    altFormat: "d/m/Y",
  });
  flatpickr(".flatpick-input-datetime", {
    dateFormat: "d/m/Y H:i",
    altInput: true,
    altFormat: "d/m/Y H:i",
  });
});
import "@hotwired/turbo-rails"
