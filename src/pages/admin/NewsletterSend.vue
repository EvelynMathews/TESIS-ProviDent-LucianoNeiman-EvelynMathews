<script src="./newsletter-send.js"></script>

<template>
  <AdminLayout>
    <RouterLink to="/admin/newsletter" class="back-link">
      <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
        <path d="M19 12H5M12 19l-7-7 7-7" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
      </svg>
      Volver al newsletter
    </RouterLink>

    <div class="edit-header">
      <h1 class="edit-title">Escribir newsletter</h1>
      <p class="edit-subtitle">Mandate una prueba primero para ver cómo llega el email.</p>
    </div>

    <div v-if="loading" class="loading-spinner">
      <p>Cargando...</p>
    </div>

    <div v-else-if="loadError" class="alert alert-error">
      {{ loadError }}
    </div>

    <div v-else class="send-grid">
      <form class="form-card" novalidate @submit.prevent="sendTest">
        <h2 class="form-card-title">Contenido</h2>

        <div class="form-group">
          <label for="newsletter-subject" class="form-label">Asunto *</label>
          <input id="newsletter-subject" v-model="form.subject" type="text" class="form-input" :maxlength="maxSubject"
            placeholder="Ej.: Jornadas de implantología, 5 al 7 de noviembre" required />
        </div>

        <div class="form-group">
          <label for="newsletter-message" class="form-label">Mensaje *</label>
          <textarea id="newsletter-message" v-model="form.message" rows="10" class="form-input" :maxlength="maxMessage"
            aria-describedby="newsletter-message-help" required></textarea>
          <p id="newsletter-message-help" class="form-help-text">Dejá una línea vacía para separar párrafos.</p>
        </div>

        <div class="form-group">
          <label for="newsletter-news" class="form-label">Sumar el link a una noticia (opcional)</label>
          <select id="newsletter-news" v-model="form.newsId" class="form-input" @change="useNewsTitle">
            <option value="">Ninguna</option>
            <option v-for="item in news" :key="item.id" :value="item.id">{{ item.title }}</option>
          </select>
        </div>

        <div class="form-group">
          <label for="newsletter-test-to" class="form-label">Enviar la prueba a</label>
          <input id="newsletter-test-to" v-model="form.testTo" type="email" class="form-input" autocomplete="email"
            inputmode="email" aria-describedby="newsletter-test-help" />
          <p id="newsletter-test-help" class="form-help-text">Sin dominio propio, Resend solo entrega al email con el que se creó la cuenta de Resend.</p>
        </div>

        <div v-if="sendError" class="alert alert-error" role="alert">{{ sendError }}</div>
        <div v-if="result" class="alert alert-success" role="status">{{ resultText }}</div>

        <div class="send-actions">
          <button type="submit" class="btn btn-secondary" :disabled="!canSendTest">Enviar prueba</button>
          <button type="button" class="btn btn-primary" :disabled="!canSendAll" @click="askSendAll">{{ sendAllLabel }}</button>
        </div>
      </form>

      <section class="form-card" aria-labelledby="preview-title">
        <h2 id="preview-title" class="form-card-title">Vista previa</h2>
        <div class="email-preview">
          <p class="email-preview-brand">ProviDent</p>
          <div class="email-preview-body">
            <p class="email-preview-subject">{{ previewSubject }}</p>
            <p v-for="(paragraph, index) in previewParagraphs" :key="index" class="email-preview-paragraph">{{ paragraph }}</p>
            <p v-if="selectedNews" class="email-preview-button">Leer: {{ selectedNews.title }}</p>
          </div>
          <p class="email-preview-footer">Recibís este email porque te anotaste al newsletter de ProviDent. Darme de baja.</p>
        </div>
      </section>
    </div>

    <ConfirmModal v-if="confirmOpen" title="¿Enviar el newsletter?" :message="confirmMessage"
      confirm-text="Enviar" :danger="false" :loading="sending" @confirm="sendAll" @cancel="cancelSend" />
  </AdminLayout>
</template>

<style src="./product-edit.css" scoped></style>
<style src="./newsletter-send.css" scoped></style>
