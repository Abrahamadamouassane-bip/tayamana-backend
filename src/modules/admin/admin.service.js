const bcrypt = require('bcryptjs');
const db     = require('../../config/db');

class AppError extends Error {
  constructor(msg, code = 400) { super(msg); this.statusCode = code; }
}

// ── SCHOOL SETTINGS ───────────────────────────────────────
async function getSettings() {
  const [[row]] = await db.query('SELECT * FROM school_settings LIMIT 1');
  return row;
}
async function updateSettings(data) {
  await db.query(`UPDATE school_settings SET
    school_name = ?, address = ?, phone = ?, email = ?, logo_url = ?,
    currency = ?, academic_fee = ?
    WHERE id = 1`,
    [data.schoolName, data.address, data.phone, data.email, data.logoUrl,
     data.currency, data.academicFee]);
}

// ── SCHOOL YEARS ──────────────────────────────────────────
async function getSchoolYears() {
  const [rows] = await db.query('SELECT * FROM school_years ORDER BY start_date DESC');
  return rows;
}
async function createSchoolYear({ label, startDate, endDate }) {
  await db.query('UPDATE school_years SET is_active = 0');
  const [r] = await db.query(
    'INSERT INTO school_years (label, start_date, end_date, is_active) VALUES (?, ?, ?, 1)',
    [label, startDate, endDate],
  );
  return r.insertId;
}
async function promoteStudents({ fromYearId, toYearId, promotions }) {
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    for (const { studentId, newClassId, status } of promotions) {
      const [[s]] = await conn.query('SELECT class_id FROM students WHERE id = ?', [studentId]);
      if (!s) continue;
      await conn.query(
        'INSERT INTO student_history (student_id, class_id, school_year_id, status) VALUES (?,?,?,?)',
        [studentId, s.class_id, fromYearId, status],
      );
      if (status !== 'transferred') {
        await conn.query('UPDATE students SET class_id = ? WHERE id = ?', [newClassId, studentId]);
      }
    }
    await conn.commit();
  } catch (e) { await conn.rollback(); throw e; }
  finally { conn.release(); }
}

// ── STUDENTS ──────────────────────────────────────────────
async function getStudents() {
  const [rows] = await db.query(`
    SELECT s.*, c.name AS class_name, c.level,
           u.full_name AS parent_name, u.phone AS parent_phone
    FROM students s
    LEFT JOIN classes c ON c.id = s.class_id
    LEFT JOIN users   u ON u.id = s.parent_id
    WHERE s.is_active = 1
    ORDER BY s.last_name, s.first_name
  `);
  return rows;
}
async function getStudentById(id) {
  const [[row]] = await db.query(`
    SELECT s.*, c.name AS class_name, c.level,
           u.full_name AS parent_name, u.phone AS parent_phone
    FROM students s
    LEFT JOIN classes c ON c.id = s.class_id
    LEFT JOIN users   u ON u.id = s.parent_id
    WHERE s.id = ? AND s.is_active = 1
  `, [id]);
  if (!row) throw new AppError('Élève introuvable.', 404);
  return row;
}
async function createStudent(data) {
  const [r] = await db.query(
    `INSERT INTO students (first_name, last_name, birth_date, gender, class_id, parent_id)
     VALUES (?, ?, ?, ?, ?, ?)`,
    [data.firstName, data.lastName, data.birthDate || null,
     data.gender || null, data.classId, data.parentId || null],
  );
  return r.insertId;
}
async function updateStudent(id, data) {
  await db.query(
    `UPDATE students SET first_name=?, last_name=?, birth_date=?, gender=?, class_id=?, parent_id=?
     WHERE id = ?`,
    [data.firstName, data.lastName, data.birthDate || null,
     data.gender || null, data.classId, data.parentId || null, id],
  );
}
async function deleteStudent(id) {
  await db.query('UPDATE students SET is_active = 0 WHERE id = ?', [id]);
}
async function assignParent(studentId, parentId) {
  await db.query('UPDATE students SET parent_id = ? WHERE id = ?', [parentId, studentId]);
}

// Student sub-resources (for admin detail view)
async function getStudentGrades(studentId) {
  const [rows] = await db.query(`
    SELECT g.*, u.full_name AS teacher_name
    FROM grades g JOIN users u ON u.id = g.teacher_id
    WHERE g.student_id = ? ORDER BY g.graded_at DESC
  `, [studentId]);
  return rows;
}
async function getStudentAbsences(studentId) {
  const [rows] = await db.query(`
    SELECT a.*, u.full_name AS marked_by_name, c.name AS class_name
    FROM attendance a
    JOIN users   u ON u.id = a.marked_by
    JOIN classes c ON c.id = a.class_id
    WHERE a.student_id = ? ORDER BY a.date DESC
  `, [studentId]);
  return rows;
}
async function getStudentPayments(studentId) {
  const [rows] = await db.query(`
    SELECT p.*, u.full_name AS recorded_by_name, sy.label AS school_year
    FROM payments p
    JOIN users u ON u.id = p.recorded_by
    JOIN school_years sy ON sy.id = p.school_year_id
    WHERE p.student_id = ? ORDER BY p.payment_date DESC
  `, [studentId]);
  return rows;
}

// ── CLASSES ───────────────────────────────────────────────
async function getClasses() {
  const [rows] = await db.query(`
    SELECT c.*, sy.label AS school_year_label,
           COUNT(DISTINCT s.id)  AS student_count,
           COUNT(DISTINCT ct.id) AS teacher_count
    FROM classes c
    JOIN school_years sy ON sy.id = c.school_year_id
    LEFT JOIN students s  ON s.class_id = c.id AND s.is_active = 1
    LEFT JOIN class_teachers ct ON ct.class_id = c.id
    WHERE c.is_active = 1
    GROUP BY c.id
    ORDER BY c.level, c.name
  `);
  return rows;
}
async function createClass({ name, level, section, schoolYearId }) {
  const [r] = await db.query(
    'INSERT INTO classes (name, level, section, school_year_id) VALUES (?, ?, ?, ?)',
    [name, level, section || null, schoolYearId],
  );
  return r.insertId;
}
async function deleteClass(id) {
  await db.query('UPDATE classes SET is_active = 0 WHERE id = ?', [id]);
}

// ── TEACHERS ──────────────────────────────────────────────
async function getTeachers() {
  const [rows] = await db.query(`
    SELECT u.id, u.full_name, u.phone, u.email, u.subject, u.is_active, u.created_at,
           GROUP_CONCAT(DISTINCT c.name ORDER BY c.name SEPARATOR ', ') AS assigned_classes
    FROM users u
    LEFT JOIN class_teachers ct ON ct.teacher_id = u.id
    LEFT JOIN classes c ON c.id = ct.class_id
    WHERE u.role = 'teacher'
    GROUP BY u.id
    ORDER BY u.full_name
  `);
  return rows;
}
async function createTeacher(data) {
  const code = 'T' + Math.random().toString(36).slice(2, 8).toUpperCase();
  const [r] = await db.query(
    `INSERT INTO users (full_name, phone, email, role, subject, unique_code, is_first_login, is_active)
     VALUES (?, ?, ?, 'teacher', ?, ?, 1, 1)`,
    [data.fullName, data.phone, data.email || null, data.subject || null, code],
  );
  return { id: r.insertId, code };
}
async function updateTeacher(id, data) {
  await db.query(
    'UPDATE users SET full_name=?, phone=?, email=?, subject=? WHERE id=? AND role="teacher"',
    [data.fullName, data.phone, data.email || null, data.subject || null, id],
  );
}
async function deleteTeacher(id) {
  await db.query('UPDATE users SET is_active = 0 WHERE id = ? AND role = "teacher"', [id]);
}
async function assignTeacherToClass({ classId, teacherId, subject }) {
  await db.query(
    `INSERT INTO class_teachers (class_id, teacher_id, subject)
     VALUES (?,?,?) ON DUPLICATE KEY UPDATE subject = VALUES(subject)`,
    [classId, teacherId, subject],
  );
}
async function removeTeacherFromClass(classId, teacherId) {
  await db.query('DELETE FROM class_teachers WHERE class_id=? AND teacher_id=?', [classId, teacherId]);
}

// ── PARENTS ───────────────────────────────────────────────
async function getParents() {
  const [rows] = await db.query(`
    SELECT u.id, u.full_name, u.phone, u.email, u.unique_code, u.is_first_login, u.created_at,
           COUNT(s.id) AS children_count
    FROM users u
    LEFT JOIN students s ON s.parent_id = u.id AND s.is_active = 1
    WHERE u.role = 'parent' AND u.is_active = 1
    GROUP BY u.id ORDER BY u.full_name
  `);
  return rows;
}
async function generateParentCode({ fullName, phone, studentId }) {
  const [[existing]] = await db.query('SELECT id, unique_code FROM users WHERE phone=? AND role="parent"', [phone]);
  if (existing) {
    if (studentId) await db.query('UPDATE students SET parent_id=? WHERE id=?', [existing.id, studentId]);
    return { code: existing.unique_code, isExisting: true };
  }
  const code = 'P' + Math.random().toString(36).slice(2, 8).toUpperCase();
  const [r] = await db.query(
    `INSERT INTO users (full_name, phone, role, unique_code, is_first_login, is_active)
     VALUES (?,?,'parent',?,1,1)`,
    [fullName, phone, code],
  );
  if (studentId) await db.query('UPDATE students SET parent_id=? WHERE id=?', [r.insertId, studentId]);
  return { code, parentId: r.insertId };
}

// ── PAYMENTS ──────────────────────────────────────────────
async function getPayments() {
  const [rows] = await db.query(`
    SELECT p.*, CONCAT(s.first_name,' ',s.last_name) AS student_name,
           c.name AS class_name, sy.label AS school_year, u.full_name AS recorded_by_name
    FROM payments p
    JOIN students s    ON s.id = p.student_id
    JOIN classes  c    ON c.id = s.class_id
    JOIN school_years sy ON sy.id = p.school_year_id
    JOIN users u       ON u.id = p.recorded_by
    ORDER BY p.payment_date DESC
  `);
  return rows;
}
async function recordPayment(data, recordedBy) {
  const [r] = await db.query(
    `INSERT INTO payments (student_id, school_year_id, amount, tranche, payment_date, payment_method, notes, recorded_by)
     VALUES (?,?,?,?,?,?,?,?)`,
    [data.studentId, data.schoolYearId, data.amount, data.tranche,
     data.paymentDate || new Date().toISOString().slice(0,10),
     data.paymentMethod || 'cash', data.notes || null, recordedBy],
  );
  return r.insertId;
}
async function deletePayment(id) {
  await db.query('DELETE FROM payments WHERE id = ?', [id]);
}

// ── ABSENCES ──────────────────────────────────────────────
async function getAttendanceByClass(classId, date) {
  const [rows] = await db.query(`
    SELECT s.id AS student_id, CONCAT(s.first_name,' ',s.last_name) AS student_name,
           a.status, a.reason
    FROM students s
    LEFT JOIN attendance a ON a.student_id = s.id AND a.class_id = ? AND a.date = ?
    WHERE s.class_id = ? AND s.is_active = 1
    ORDER BY s.last_name, s.first_name
  `, [classId, date, classId]);
  return rows;
}
async function justifyAbsence({ studentId, classId, date, reason }) {
  const [r] = await db.query(
    `UPDATE attendance SET status='excused', reason=?
     WHERE student_id=? AND class_id=? AND date=?`,
    [reason, studentId, classId, date],
  );
  if (!r.affectedRows) throw new AppError('Absence introuvable.', 404);
}

// ── NOTICES ───────────────────────────────────────────────
async function getNotices() {
  const [rows] = await db.query(`
    SELECT n.*, u.full_name AS published_by_name
    FROM notices n JOIN users u ON u.id = n.published_by
    ORDER BY n.created_at DESC
  `);
  return rows;
}
async function createNotice(data, publishedBy) {
  const [r] = await db.query(
    `INSERT INTO notices (title, content, type, target_role, published_by)
     VALUES (?,?,?,?,?)`,
    [data.title, data.content, data.type || 'info', data.targetRole || 'all', publishedBy],
  );
  return r.insertId;
}
async function updateNotice(id, data) {
  await db.query(
    'UPDATE notices SET title=?, content=?, type=?, target_role=?, is_active=? WHERE id=?',
    [data.title, data.content, data.type, data.targetRole, data.isActive ? 1 : 0, id],
  );
}
async function deleteNotice(id) {
  await db.query('DELETE FROM notices WHERE id = ?', [id]);
}
async function toggleNotice(id, isActive) {
  await db.query('UPDATE notices SET is_active=? WHERE id=?', [isActive ? 1 : 0, id]);
}

module.exports = {
  getSettings, updateSettings,
  getSchoolYears, createSchoolYear, promoteStudents,
  getStudents, getStudentById, createStudent, updateStudent, deleteStudent, assignParent,
  getStudentGrades, getStudentAbsences, getStudentPayments,
  getClasses, createClass, deleteClass,
  getTeachers, createTeacher, updateTeacher, deleteTeacher,
  assignTeacherToClass, removeTeacherFromClass,
  getParents, generateParentCode,
  getPayments, recordPayment, deletePayment,
  getAttendanceByClass, justifyAbsence,
  getNotices, createNotice, updateNotice, deleteNotice, toggleNotice,
};
