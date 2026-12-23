// Distinguish application HTTP errors from system/SQLSTATE error codes.
export class RequestError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

export function httpErrorResponse(error) {
  if (error instanceof RequestError && [400, 413].includes(error.status)) {
    return {status: error.status, message: error.message};
  }
  // Database and operating-system error messages belong in the server log.
  return {status: 500, message: 'Ошибка сервера'};
}
