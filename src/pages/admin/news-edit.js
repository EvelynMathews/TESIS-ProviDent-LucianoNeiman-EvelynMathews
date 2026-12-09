/**
 * Formulario de noticias del Panel de Administración: crea (`/admin/news/new`)
 * o edita (`/admin/news/:id/edit`) una nota con su imagen.
 */

import { getNewsById, saveNews } from '../../services/news'
import { showToast } from '../../services/toast'
import AdminLayout from '../../components/admin/AdminLayout.vue'
import { imageFileError, IMAGE_HINT } from '../../services/image-compress'

const toDateInput = (date) => new Date(date).toLocaleDateString('en-CA')

export default {
    name: 'AdminNewsEdit',
    components: {
        AdminLayout
    },
    data() {
        return {
            imageHint: IMAGE_HINT,
            form: {
                title: '',
                preview: '',
                content: '',
                published_at: toDateInput(new Date()),
                is_published: true
            },
            today: toDateInput(new Date()),
            imageFile: null,
            imagePreview: null,
            loading: false,
            saving: false,
            loadError: '',
            saveError: ''
        }
    },
    computed: {
        pageTitle() {
            return this.newsId ? 'Editar noticia' : 'Nueva noticia'
        },
        imageButtonLabel() {
            return this.imagePreview ? 'Cambiar imagen' : 'Subir imagen'
        },
        saveLabel() {
            if (this.saving) return 'Guardando...'
            return this.newsId ? 'Guardar cambios' : 'Crear noticia'
        },
        newsId() {
            return this.$route.params.id || null
        }
    },
    methods: {
        async loadNews() {
            this.loading = true
            try {
                const news = await getNewsById(this.newsId)
                if (!news) {
                    this.loadError = 'No encontramos esta noticia. Puede que haya sido eliminada.'
                    return
                }
                this.form = {
                    title: news.title || '',
                    preview: news.preview || '',
                    content: news.content || '',
                    published_at: toDateInput(news.published_at || new Date()),
                    is_published: !!news.is_published
                }
                this.imagePreview = news.image
            } catch (error) {
                console.error('Error al cargar la noticia:', error)
                this.loadError = 'No se pudo cargar la noticia. Intentá de nuevo más tarde.'
            } finally {
                this.loading = false
            }
        },
        onImageChange(event) {
            const file = event.target.files[0]
            event.target.value = ''
            if (!file) return
            this.saveError = ''
            const error = imageFileError(file)
            if (error) {
                this.showError(error)
                return
            }
            this.imageFile = file
            this.imagePreview = URL.createObjectURL(file)
        },
        showError(message) {
            this.saveError = message
            window.scrollTo({ top: 0, behavior: 'smooth' })
        },
        async submitNews() {
            this.saveError = ''
            const f = this.form
            if ([f.title, f.preview, f.content, f.published_at].some(value => !value.trim())) {
                this.showError('Completá todos los campos obligatorios (*)')
                return
            }
            if (f.published_at > this.today) {
                this.showError('La fecha de publicación no puede ser futura')
                return
            }
            if (!this.newsId && !this.imageFile) {
                this.showError('Subí una imagen para la noticia')
                return
            }

            this.saving = true
            try {
                await saveNews(this.newsId, {
                    title: f.title.trim(),
                    preview: f.preview.trim(),
                    content: f.content.trim(),
                    published_at: new Date(`${f.published_at}T12:00:00`).toISOString(),
                    is_published: f.is_published
                }, this.imageFile)
                showToast(this.newsId ? 'Noticia actualizada correctamente' : 'Noticia creada correctamente')
                this.$router.push('/admin/news')
            } catch (error) {
                console.error('Error al guardar la noticia:', error)
                this.showError(`No se pudo guardar la noticia: ${error.message}`)
            } finally {
                this.saving = false
            }
        }
    },
    mounted() {
        if (this.newsId) this.loadNews()
    }
}
