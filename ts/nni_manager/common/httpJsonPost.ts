// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';

import { originAuthorizationHeaders, OriginCredential, BasicAuthorization } from './httpBearerAuthorization';
import { decodedJsonLimits } from './httpBoundedJson';
import { HttpBudgetError } from './httpOperationBudget';

export interface JsonPostRequest {
    readonly body: string;
    readonly contentType: 'application/json' | 'application/x-www-form-urlencoded';
    readonly oidcClientBasic?: BasicAuthorization;
}

/** Snapshot immutable, already serialized caller input. Bounds transport bytes,
 * not caller serialization allocations or process RSS. No arbitrary headers. */
export function prepareJsonPost(request: JsonPostRequest, bearerToken?: OriginCredential): JsonPostRequest & { readonly bytes: number } {
    if (!request) {
        throw new HttpBudgetError('invalid');
    }
    const { body, contentType, oidcClientBasic } = request;
    if (typeof body !== 'string' ||
        (contentType !== 'application/json' && contentType !== 'application/x-www-form-urlencoded') ||
        (contentType === 'application/x-www-form-urlencoded' && bearerToken !== undefined) ||
        (oidcClientBasic !== undefined && (contentType !== 'application/x-www-form-urlencoded' || oidcClientBasic === null || oidcClientBasic.kind !== 'basic'))) {
        throw new HttpBudgetError('invalid');
    }
    const bytes = Buffer.byteLength(body, 'utf8');
    if (bytes === 0 || bytes > decodedJsonLimits.kubernetesRequest) {
        throw new HttpBudgetError('invalid');
    }
    if (bearerToken !== undefined) {
        originAuthorizationHeaders(bearerToken);
    }
    if (oidcClientBasic !== undefined) { originAuthorizationHeaders(oidcClientBasic); }
    return Object.freeze({ body, contentType, bytes, ...(oidcClientBasic === undefined ? {} : { oidcClientBasic: Object.freeze({ ...oidcClientBasic }) }) });
}

export function jsonPostHeaders(request: JsonPostRequest, bearerToken?: OriginCredential): Record<string, string> {
    const prepared = prepareJsonPost(request, bearerToken);
    const authorization = prepared.oidcClientBasic ?? bearerToken;
    return { 'content-type': prepared.contentType,
        ...(authorization === undefined ? {} : originAuthorizationHeaders(authorization)) };
}
