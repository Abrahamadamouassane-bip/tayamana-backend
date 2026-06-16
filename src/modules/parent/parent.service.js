const db = require('../../config/db');

class AppError extends Error {
  constructor(msg, code = 400) { super(msg); this.statusCode = code; }
}

async function getMyChildren(parentId) {
  const [rows] = await db.query(`
    SELECT s.id, s.first_name, s.last_name, s.birth_date, s.gender,
           c.name AS class_name, c.level
    FROM students s JOIN classes c ON c.id = s.class_id
    WHERE s.parent_id = ? AND s.is_active = 1
    ORDER BY s.first_name
  `, [parentId]);
  return rows;
}

async function assertParentOwns(parentId, studentId) {
  const [[s]] = await db.query(
    'SELECT id FROM students WHERE id=? AND parent_id=? AND is_active=1',
    [studentId, parentId],
  );
  if (!s) throw new AppError('Accès refusé ou élève introuvable.', 403);
}

async function getChildGrades(parentId, studentId) {
  await assertParentOwns(parentId, studentId);
  const [rows] = await db.query(`
    SELECT g.subject, g.label, g.value, g.coefficient, g.trimester, g.graded_at,
           u.full_name AS teacher_name
    FROM grades g JOIN users u ON u.id = g.teacher_id
    WHERE g.student_id = ?
    ORDER BY g.graded_at DESC
  `, [studentId]);
  return rows;
}

async function getChildAbsences(parentId, studentId) {
  await assertParentOwns(parentId, studentId);
  const [rows] = await db.query(`
    SELECT a.date, a.status, a.reason, c.name AS class_name
    FROM attendance a JOIN classes c ON c.id = a.class_id
    WHERE a.student_id = ? ORDER BY a.date DESC
  `, [studentId]);
  return rows;
}

async function getChildHomework(parentId, studentId) {
  await assertParentOwns(parentId, studentId);
  const [[s]] = await db.query('SELECT class_id FROM students WHERE id=?', [studentId]);
  const [rows] = await db.query(`
    SELECT h.subject, h.description, h.due_date, u.full_name AS teacher_name
    FROM homework h JOIN users u ON u.id = h.teacher_id
    WHERE h.class_id = ? ORDER BY h.due_date
  `, [s.class_id]);
  return rows;
}

async function getChildPayments(parentId, studentId) {
  await assertParentOwns(parentId, studentId);
  const [rows] = await db.query(`
    SELECT p.amount, p.tranche, p.payment_date, p.payment_method, p.notes,
           sy.label AS school_year
    FROM payments p JOIN school_years sy ON sy.id = p.school_year_id
    WHERE p.student_id = ? ORDER BY p.payment_date DESC
  `, [studentId]);
  return rows;
}

async function getChildSchedule(parentId, studentId) {
  await assertParentOwns(parentId, studentId);
  const [[s]] = await db.query('SELECT class_id FROM students WHERE id=?', [studentId]);
  const [rows] = await db.query(`
    SELECT sc.day_of_week, sc.start_time, sc.end_time, sc.subject, sc.room,
           u.full_name AS teacher_name
    FROM schedules sc JOIN users u ON u.id = sc.teacher_id
    WHERE sc.class_id = ? ORDER BY FIELD(sc.day_of_week,'lundi','mardi','mercredi','jeudi','vendredi','samedi'), sc.start_time
  `, [s.class_id]);
  return rows;
}

async function getNotices(parentId) {
  const [rows] = await db.query(`
    SELECT title, content, type, created_at
    FROM notices
    WHERE is_active=1 AND target_role IN ('all','parent')
    ORDER BY created_at DESC
  `);
  return rows;
}

module.exports = {
  getMyChildren, getChildGrades, getChildAbsences,
  getChildHomework, getChildPayments, getChildSchedule, getNotices,
};
