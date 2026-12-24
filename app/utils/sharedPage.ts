// A shared link opens a separate SPA session, even for a signed-in viewer.
export const sharedUserId = import.meta.client ? new URLSearchParams(location.search).get('view') : null;
export const viewingSharedPage = sharedUserId !== null;
