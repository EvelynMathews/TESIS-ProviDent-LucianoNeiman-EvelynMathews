<script src="./newsletter.js"></script>

<template>
  <AdminLayout>
    <div class="page-header">
      <div>
        <h1 class="page-title">Newsletter</h1>
        <p class="page-subtitle">Personas que se anotaron desde Noticias para enterarse de los próximos eventos</p>
      </div>
      <div class="header-actions">
        <RouterLink to="/admin/newsletter/enviar" class="btn btn-primary">
          <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
            <path d="M22 2L11 13M22 2l-7 20-4-9-9-4 20-7z" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
          </svg>
          Escribir newsletter
        </RouterLink>
        <button type="button" class="btn btn-secondary" :disabled="copyDisabled" @click="copyEmails">
          <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
            <rect x="9" y="9" width="13" height="13" rx="2" stroke="currentColor" stroke-width="2"/>
            <path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1" stroke="currentColor" stroke-width="2"/>
          </svg>
          Copiar emails
        </button>
      </div>
    </div>

    <div class="stats-row">
      <div class="stat-mini">
        <div class="stat-mini-label">Suscriptores</div>
        <div class="stat-mini-value">{{ stats.total }}</div>
      </div>
      <div class="stat-mini">
        <div class="stat-mini-label">Nuevos en los últimos 30 días</div>
        <div class="stat-mini-value">{{ stats.recent }}</div>
      </div>
    </div>

    <div class="filters-section filters-single">
      <div class="filter-group">
        <label for="newsletter-search" class="filter-label">Buscar email</label>
        <input id="newsletter-search" v-model="searchQuery" type="search" class="filter-input" placeholder="nombre@mail.com" />
      </div>
    </div>

    <div v-if="loading" class="loading-state">
      <p>Cargando suscriptores...</p>
    </div>

    <div v-else-if="loadError" class="alert alert-error">
      {{ loadError }}
    </div>

    <div v-else-if="noResults" class="empty-state">
      <p>No hay suscriptores</p>
    </div>

    <div v-else class="table-container">
      <table class="ads-table">
        <thead>
          <tr>
            <th>Email</th>
            <th>Se anotó</th>
            <th>Acciones</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="subscriber in filteredSubscribers" :key="subscriber.id">
            <td class="subscriber-email">{{ subscriber.email }}</td>
            <td>{{ formatDate(subscriber.created_at) }}</td>
            <td>
              <div class="action-buttons">
                <button type="button" class="btn-icon delete" title="Dar de baja" aria-label="Dar de baja"
                  :disabled="isBusy(subscriber)" @click="askDelete(subscriber)">
                  <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
                    <path d="M3 6h18M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2" stroke="currentColor" stroke-width="2"/>
                  </svg>
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <section v-if="showCampaigns" class="campaigns" aria-labelledby="campaigns-title">
      <h2 id="campaigns-title" class="campaigns-title">Envíos anteriores</h2>
      <p v-if="!hasCampaigns" class="empty-state">Todavía no se envió ningún newsletter.</p>
      <div v-else class="table-container">
        <table class="ads-table">
          <thead>
            <tr>
              <th>Asunto</th>
              <th>Noticia</th>
              <th>Entregados</th>
              <th>Enviado</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="campaign in campaigns" :key="campaign.id">
              <td class="subscriber-email">{{ campaign.subject }}</td>
              <td>{{ newsTitle(campaign) }}</td>
              <td>{{ deliveredLabel(campaign) }}</td>
              <td>{{ sentAt(campaign) }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </section>

    <div v-if="subscriberToDelete" class="modal-overlay" @click.self="cancelDelete">
      <div v-dialog="cancelDelete" class="modal-content" role="dialog" aria-modal="true" aria-labelledby="delete-subscriber-title">
        <h2 id="delete-subscriber-title" class="modal-title">Dar de baja</h2>
        <p class="modal-body">
          ¿Querés quitar a {{ subscriberToDelete.email }} del newsletter? Esta acción no se puede deshacer.
        </p>
        <div class="modal-actions">
          <button type="button" class="btn btn-secondary" @click="cancelDelete">Cancelar</button>
          <button type="button" class="btn btn-danger" :disabled="isBusy(subscriberToDelete)" @click="deleteSubscriber">
            {{ deleteLabel }}
          </button>
        </div>
      </div>
    </div>
  </AdminLayout>
</template>

<style src="./classifieds.css" scoped></style>
<style src="./newsletter.css" scoped></style>
