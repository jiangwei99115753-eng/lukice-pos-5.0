export class HttpError extends Error {
  readonly status: number;
  readonly code: string;
  readonly detail?: unknown;

  constructor(status: number, code: string, message: string, detail?: unknown) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.code = code;
    this.detail = detail;
  }

  static badRequest(message: string, detail?: unknown): HttpError {
    return new HttpError(400, 'bad_request', message, detail);
  }
  static unauthorized(message = 'Unauthorized'): HttpError {
    return new HttpError(401, 'unauthorized', message);
  }
  static forbidden(message = 'Forbidden'): HttpError {
    return new HttpError(403, 'forbidden', message);
  }
  static notFound(message = 'Not found'): HttpError {
    return new HttpError(404, 'not_found', message);
  }
  static conflict(message: string): HttpError {
    return new HttpError(409, 'conflict', message);
  }
  static tooMany(message = 'Too many requests'): HttpError {
    return new HttpError(429, 'too_many_requests', message);
  }
  static internal(message = 'Internal server error', detail?: unknown): HttpError {
    return new HttpError(500, 'internal', message, detail);
  }
  static upstream(message: string, detail?: unknown): HttpError {
    return new HttpError(502, 'upstream_error', message, detail);
  }
}
