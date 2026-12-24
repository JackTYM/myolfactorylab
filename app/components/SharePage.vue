<script setup lang="ts">
const neon = useNeon();
const owner = useAuthStore().user!;
const link = `${location.origin}/?view=${encodeURIComponent(owner.id)}`;
const open = ref(false);
const enabled = ref<boolean | null>(null);
const busy = ref(false);
const message = ref('');

async function sharing(action: 'load' | 'enable' | 'disable') {
  open.value = true;
  busy.value = true;
  message.value = '';
  try {
    const table = neon.from('shared_pages');
    const { data, error } = await (action === 'load'
      ? table.select('user_id').eq('user_id', owner.id)
      : action === 'enable'
        ? table.insert({ user_id: owner.id }).select('user_id')
        : table.delete().eq('user_id', owner.id).select('user_id'));
    if (error) throw error;
    enabled.value = action !== 'disable' && !!data?.length;
  } catch {
    enabled.value = null;
    message.value = 'Couldn’t confirm sharing status. Please try again.';
  } finally {
    busy.value = false;
  }
}

async function copyLink() {
  try {
    await navigator.clipboard.writeText(link);
    message.value = 'Link copied';
  } catch {
    message.value = 'Select the link above to copy it manually.';
  }
}
</script>

<template>
  <button type="button" style="margin-left: auto; padding: 10px; color: var(--brass-bright)" :disabled="busy" @click="sharing('load')">Share</button>
  <Sheet v-if="open" title="Share your lab" @close="open = false">
    <p>Anyone with your user ID can view all current and future combos, photos, usage reports, wish list and notes without signing in. They can’t edit them.</p>
    <p>Turning sharing off blocks new visits. Turning it back on restores the same link.</p>
    <template v-if="enabled && !busy">
      <input aria-label="Read-only link" readonly :value="link" style="width: 100%; padding: 10px; margin-bottom: 12px" @focus="($event.target as HTMLInputElement).select()" />
      <UiPrimaryButton @click="copyLink">Copy link</UiPrimaryButton>
      <UiPrimaryButton tone="danger" @click="sharing('disable')">Stop sharing</UiPrimaryButton>
    </template>
    <UiPrimaryButton v-else :disabled="busy" @click="sharing(enabled === null ? 'load' : 'enable')">
      {{ busy ? 'Checking…' : enabled === null ? 'Retry' : 'Enable sharing' }}
    </UiPrimaryButton>
    <p role="status">{{ message }}</p>
  </Sheet>
</template>
