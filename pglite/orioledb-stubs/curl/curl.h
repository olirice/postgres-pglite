/*
 * Minimal libcurl stub for the PGlite/WASM OrioleDB build.
 *
 * OrioleDB links libcurl only for its S3 (decoupled storage) feature. PGlite
 * runs single-process in WebAssembly with no networking, and orioledb.s3_mode
 * is never enabled, so the S3 code paths are dead. The builder image has no
 * WASM libcurl, so we satisfy the compile/link against this stub. Every
 * function aborts if actually reached, which only happens if S3 is wrongly
 * enabled.
 *
 * Only the symbols OrioleDB's src/s3 actually references are declared.
 */
#ifndef PGLITE_CURL_STUB_H
#define PGLITE_CURL_STUB_H

#include <stddef.h>

typedef void CURL;

typedef enum {
	CURLE_OK = 0,
	CURLE_FAILED_INIT = 2
} CURLcode;

typedef enum {
	CURLOPT_URL = 10002,
	CURLOPT_WRITEFUNCTION = 20011,
	CURLOPT_WRITEDATA = 10001,
	CURLOPT_HTTPHEADER = 10023,
	CURLOPT_CUSTOMREQUEST = 10036,
	CURLOPT_POSTFIELDS = 10015,
	CURLOPT_POSTFIELDSIZE = 60,
	CURLOPT_CAINFO = 10065
} CURLoption;

typedef enum {
	CURLINFO_RESPONSE_CODE = 0x200002
} CURLINFO;

struct curl_slist {
	char *data;
	struct curl_slist *next;
};

extern CURL *curl_easy_init(void);
extern void curl_easy_cleanup(CURL *handle);
extern CURLcode curl_easy_setopt(CURL *handle, CURLoption option, ...);
extern CURLcode curl_easy_perform(CURL *handle);
extern CURLcode curl_easy_getinfo(CURL *handle, CURLINFO info, ...);
extern struct curl_slist *curl_slist_append(struct curl_slist *list, const char *data);
extern void curl_slist_free_all(struct curl_slist *list);

#endif							/* PGLITE_CURL_STUB_H */
