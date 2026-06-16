const { verify } = require('../utils/jwt');
const { fail }   = require('../utils/response');

function authenticate(req, res, next) {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) return fail(res, 'Token manquant.', 401);

  try {
    req.user = verify(header.slice(7));
    next();
  } catch {
    return fail(res, 'Token invalide ou expiré.', 401);
  }
}

function authorize(...roles) {
  return (req, res, next) => {
    if (!roles.includes(req.user?.role)) return fail(res, 'Accès refusé.', 403);
    next();
  };
}

module.exports = { authenticate, authorize };
