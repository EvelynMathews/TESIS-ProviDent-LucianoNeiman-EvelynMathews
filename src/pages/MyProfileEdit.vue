<script>
/**
 * Propósito: Vista para que el usuario edite su información personal y avatar.
 * Función: Permitir al usuario actualizar su nombre, apellido, biografía, ubicación y subir una nueva foto de perfil (avatar).
 * Cómo funciona: Al montarse carga el perfil actual desde Supabase (`getUserProfileById`) para precargar el formulario.
 * `handleFileChange` valida el archivo y muestra la vista previa. `handleSubmit` achica el avatar, lo sube
 * (si cambió) a Storage y llama a `updateAuthUser` para guardar los cambios en `users` y `user_profiles`.
 * El cambio de contraseña vive en `PasswordChangeForm` y la foto en `AvatarPicker`.
 */
import { updateAuthUser } from '../services/auth'
import { showToast } from '../services/toast'
import { getUserProfileById, normalizePhone, isValidPhone } from '../services/user-profiles'
import { supabase } from '../services/supabase'
import { clearCache } from '../services/cache'
import { compressImage, fileExtension } from '../services/image-compress'
import AvatarPicker from '../components/profile/AvatarPicker.vue'
import PasswordChangeForm from '../components/profile/PasswordChangeForm.vue'

export default {
    name: 'MyProfileEdit',
    components: { AvatarPicker, PasswordChangeForm },
    data() {
        return {
            userId: null,
            formData: {
                first_name: '',
                last_name: '',
                email: '',
                phone: '',
                bio: '',
                location: '',
            },
            avatarFile: null,
            avatarPreview: '',
            loadingProfile: true,
            loading: false,
            error: '',
            touched: false,
        }
    },
    computed: {
        nameError() {
            return this.touched && !this.formData.first_name.trim() ? 'El nombre no puede quedar vacío.' : ''
        },
        lastNameError() {
            return this.touched && !this.formData.last_name.trim() ? 'El apellido no puede quedar vacío.' : ''
        },
        phoneError() {
            if (!this.touched) return ''
            const v = (this.formData.phone || '').trim()
            if (!v) return ''
            return isValidPhone(v) ? '' : 'Usá formato internacional, por ejemplo +5491123456789.'
        },
        bioCount() {
            return `Lo ven los compradores en tu perfil. ${this.formData.bio.length}/500`
        },
        saveLabel() {
            return this.loading ? 'Guardando…' : 'Guardar cambios'
        },
        initials() {
            return ((this.formData.first_name[0] || '') + (this.formData.last_name[0] || '')).toUpperCase() || '?'
        }
    },
    methods: {
        selectAvatar(file) {
            this.avatarFile = file
            this.avatarPreview = URL.createObjectURL(file)
        },

        async handleSubmit() {
            this.touched = true
            this.error = ''
            if (this.nameError || this.lastNameError || this.phoneError) return

            this.loading = true
            try {
                const dataToUpdate = {
                    first_name: this.formData.first_name.trim(),
                    last_name: this.formData.last_name.trim(),
                    phone: normalizePhone(this.formData.phone),
                    bio: this.formData.bio.trim(),
                    location: this.formData.location.trim(),
                }

                if (this.avatarFile) {
                    const avatar = await compressImage(this.avatarFile, { maxSide: 400 })
                    // Formato {userId}/{timestamp}.ext para cumplir las políticas RLS del bucket
                    const fileName = `${this.userId}/${Date.now()}.${fileExtension(avatar)}`
                    const { error: uploadError } = await supabase.storage
                        .from('avatars')
                        .upload(fileName, avatar, { contentType: avatar.type, cacheControl: '31536000', upsert: false })

                    if (uploadError) throw uploadError
                    dataToUpdate.avatar_url = fileName
                }

                await updateAuthUser(dataToUpdate)
                clearCache(`profile:${this.userId}`)
                showToast('Perfil actualizado correctamente')
                this.$router.push('/mi-perfil')
            } catch (error) {
                console.error('Error al guardar:', error)
                this.error = 'No pudimos guardar los cambios. Revisá tu conexión e intentá de nuevo.'
            } finally {
                this.loading = false
            }
        },
    },

    async mounted() {
        try {
            const { data } = await supabase.auth.getUser()
            this.userId = data?.user?.id || null
            if (!this.userId) return
            const profile = await getUserProfileById(this.userId)
            this.formData = {
                first_name: profile?.first_name || '',
                last_name: profile?.last_name || '',
                email: profile?.email || data.user.email || '',
                phone: profile?.phone || '',
                bio: profile?.bio || '',
                location: profile?.location || '',
            }
            this.avatarPreview = profile?.avatar_url || ''
        } catch (e) {
            this.error = 'No pudimos cargar tus datos. Recargá la página para intentar de nuevo.'
        } finally {
            this.loadingProfile = false
        }
    },
}
</script>

<template>
    <section class="page-form">
        <div class="w-full max-w-2xl">
            <RouterLink to="/mi-perfil" class="link-back mb-4">
                <svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24" aria-hidden="true"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M15 19l-7-7 7-7" /></svg>
                Mi perfil
            </RouterLink>

            <div class="panel p-6 sm:p-8">
                <h1 class="font-heading text-2xl sm:text-3xl font-bold text-gray-800 mb-6">Editar perfil</h1>

                <p v-if="loadingProfile" class="text-gray-600" role="status">Cargando tus datos…</p>

                <form v-else class="flex flex-col gap-8" novalidate @submit.prevent="handleSubmit">
                    <AvatarPicker :preview="avatarPreview" :initials="initials" @select="selectAvatar" />

                    <fieldset class="space-y-4">
                        <legend class="fieldset-title mb-3">Datos personales</legend>
                        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                            <div>
                                <label for="first-name" class="field-label">Nombre</label>
                                <input id="first-name" v-model="formData.first_name" autocomplete="given-name" class="field-input"
                                    :aria-invalid="Boolean(nameError)" aria-describedby="first-name-error" />
                                <p v-if="nameError" id="first-name-error" class="field-error">{{ nameError }}</p>
                            </div>
                            <div>
                                <label for="last-name" class="field-label">Apellido</label>
                                <input id="last-name" v-model="formData.last_name" autocomplete="family-name" class="field-input"
                                    :aria-invalid="Boolean(lastNameError)" aria-describedby="last-name-error" />
                                <p v-if="lastNameError" id="last-name-error" class="field-error">{{ lastNameError }}</p>
                            </div>
                            <div class="md:col-span-2">
                                <label for="email" class="field-label">Email</label>
                                <input id="email" :value="formData.email" type="email" readonly aria-describedby="email-hint" class="field-input field-readonly" />
                                <p id="email-hint" class="field-hint">El email es tu usuario para ingresar. Para cambiarlo, escribinos desde Soporte.</p>
                            </div>
                            <div class="md:col-span-2">
                                <label for="phone" class="field-label">Teléfono de contacto</label>
                                <input id="phone" v-model="formData.phone" type="tel" autocomplete="tel" inputmode="tel" placeholder="+5491123456789" class="field-input"
                                    :aria-invalid="Boolean(phoneError)" aria-describedby="phone-hint phone-error" />
                                <p id="phone-hint" class="field-hint">Formato internacional, con el signo +. Se lo compartimos solo con quien compró o te vendió para coordinar la entrega.</p>
                                <p v-if="phoneError" id="phone-error" class="field-error" role="alert">{{ phoneError }}</p>
                            </div>
                        </div>
                    </fieldset>

                    <fieldset class="space-y-4">
                        <legend class="fieldset-title mb-3">Perfil público</legend>
                        <div>
                            <label for="bio" class="field-label">Sobre vos</label>
                            <textarea id="bio" v-model="formData.bio" rows="4" maxlength="500" class="field-input resize-y"
                                placeholder="Ej: Odontóloga en CABA, especializada en rehabilitación oral." aria-describedby="bio-hint"></textarea>
                            <p id="bio-hint" class="field-hint">{{ bioCount }}</p>
                        </div>
                        <div>
                            <label for="location" class="field-label">Ubicación</label>
                            <input id="location" v-model="formData.location" autocomplete="address-level2" class="field-input" placeholder="Ciudad, provincia" />
                        </div>
                    </fieldset>

                    <p v-if="error" class="msg msg-error msg-big" role="alert">{{ error }}</p>

                    <div class="modal-buttons">
                        <RouterLink to="/mi-perfil" class="button button-lg button-neutral">Cancelar</RouterLink>
                        <button type="submit" class="button button-lg button-primary disabled:opacity-60" :disabled="loading">{{ saveLabel }}</button>
                    </div>
                </form>
            </div>

            <PasswordChangeForm v-if="!loadingProfile" />
        </div>
    </section>
</template>
