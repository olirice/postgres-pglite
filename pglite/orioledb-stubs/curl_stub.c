/*
 * libcurl stub implementation for the PGlite/WASM OrioleDB build. See curl.h.
 *
 * These satisfy the linker for OrioleDB's S3 objects, which are never executed
 * because orioledb.s3_mode is disabled in PGlite. If S3 is somehow enabled,
 * any call aborts loudly rather than silently misbehaving.
 */
#include "curl/curl.h"

#include <stdlib.h>
#include <stdio.h>

static void
pglite_curl_unsupported(const char *fn)
{
	fprintf(stderr,
			"orioledb: libcurl is stubbed in PGlite/WASM; S3 (%s) is not supported\n",
			fn);
	abort();
}

CURL *
curl_easy_init(void)
{
	pglite_curl_unsupported("curl_easy_init");
	return NULL;
}

void
curl_easy_cleanup(CURL *handle)
{
	(void) handle;
}

CURLcode
curl_easy_setopt(CURL *handle, CURLoption option, ...)
{
	(void) handle;
	(void) option;
	pglite_curl_unsupported("curl_easy_setopt");
	return CURLE_FAILED_INIT;
}

CURLcode
curl_easy_perform(CURL *handle)
{
	(void) handle;
	pglite_curl_unsupported("curl_easy_perform");
	return CURLE_FAILED_INIT;
}

CURLcode
curl_easy_getinfo(CURL *handle, CURLINFO info, ...)
{
	(void) handle;
	(void) info;
	pglite_curl_unsupported("curl_easy_getinfo");
	return CURLE_FAILED_INIT;
}

struct curl_slist *
curl_slist_append(struct curl_slist *list, const char *data)
{
	(void) data;
	pglite_curl_unsupported("curl_slist_append");
	return list;
}

void
curl_slist_free_all(struct curl_slist *list)
{
	(void) list;
}
