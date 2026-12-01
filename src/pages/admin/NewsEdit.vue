<script src="./news-edit.js"></script>

<template>
    <AdminLayout>
        <RouterLink to="/admin/news" class="back-link">
            <svg viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
                <path d="M19 12H5M12 19l-7-7 7-7" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
            </svg>
            Volver a noticias
        </RouterLink>

        <div v-if="loading" class="loading-spinner">
            <p>Cargando noticia...</p>
        </div>

        <div v-else-if="loadError" class="alert alert-error">
            {{ loadError }}
        </div>

        <form v-else @submit.prevent="submitNews" novalidate>
            <div class="edit-header">
                <h1 class="edit-title">{{ newsId ? 'Editar noticia' : 'Nueva noticia' }}</h1>
                <p class="edit-subtitle">Los campos con * son obligatorios</p>
            </div>

            <div v-if="saveError" class="alert alert-error" role="alert">
                {{ saveError }}
            </div>

            <div class="edit-grid">
                <div class="form-card">
                    <h2 class="form-card-title">Imagen *</h2>
                    <div class="image-preview">
                        <img v-if="imagePreview" :src="imagePreview" alt="Vista previa de la imagen" />
                        <div v-else class="image-empty">
                            <span>Sin imagen</span>
                        </div>
                    </div>
                    <label for="news-image" class="btn btn-secondary btn-block">
                        {{ imagePreview ? 'Cambiar imagen' : 'Subir imagen' }}
                    </label>
                    <input id="news-image" type="file" accept="image/jpeg,image/png,image/webp" class="file-input" @change="onImageChange" />
                    <p class="form-help-text">JPG, PNG o WebP, hasta 5 MB</p>
                </div>

                <div class="form-card">
                    <h2 class="form-card-title">Datos de la noticia</h2>
                    <div class="form-group">
                        <label for="news-title" class="form-label">Título *</label>
                        <input id="news-title" v-model="form.title" type="text" class="form-input" maxlength="120" required />
                    </div>
                    <div class="form-group">
                        <label for="news-preview" class="form-label">Bajada *</label>
                        <textarea id="news-preview" v-model="form.preview" rows="3" class="form-input" maxlength="200"
                            placeholder="Resumen que se muestra en la tarjeta del Home" required></textarea>
                        <p class="form-help-text">{{ form.preview.length }}/200 caracteres</p>
                    </div>
                    <div class="form-group">
                        <label for="news-date" class="form-label">Fecha de publicación *</label>
                        <input id="news-date" v-model="form.published_at" type="date" :max="today" class="form-input" required />
                    </div>
                    <div class="form-group">
                        <label class="toggle">
                            <input v-model="form.is_published" type="checkbox" />
                            <span>Publicar en el Home</span>
                        </label>
                        <p class="form-help-text">Si está desactivado, queda guardada como borrador</p>
                    </div>
                </div>

                <div class="form-card form-card-wide">
                    <h2 class="form-card-title">Contenido *</h2>
                    <textarea id="news-content" v-model="form.content" rows="12" class="form-input" aria-label="Contenido de la noticia"
                        placeholder="Texto completo. Dejá una línea en blanco entre párrafos." required></textarea>
                </div>
            </div>

            <div class="form-actions">
                <RouterLink to="/admin/news" class="btn btn-secondary">Cancelar</RouterLink>
                <button type="submit" class="btn btn-primary" :disabled="saving">
                    {{ saving ? 'Guardando...' : (newsId ? 'Guardar cambios' : 'Crear noticia') }}
                </button>
            </div>
        </form>
    </AdminLayout>
</template>

<style src="./product-edit.css" scoped></style>
