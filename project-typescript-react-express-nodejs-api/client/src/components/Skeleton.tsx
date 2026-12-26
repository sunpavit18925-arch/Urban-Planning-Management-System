import React from 'react';

interface SkeletonBlockProps {
  width?: string | number;
  height?: string | number;
  radius?: string | number;
  className?: string;
}

export function SkeletonBlock({ width = '100%', height = 16, radius = 4, className = '' }: SkeletonBlockProps) {
  return (
    <span
      className={`skeleton ${className}`.trim()}
      style={{ width, height, borderRadius: radius }}
      aria-hidden="true"
    />
  );
}

export function SkeletonLines({ count = 3 }: { count?: number }) {
  const widths = ['92%', '76%', '84%', '65%', '88%'];
  return (
    <div className="skeleton-lines" role="status" aria-live="polite" aria-label="กำลังโหลดข้อมูล">
      <span className="sr-only">กำลังโหลดข้อมูล...</span>
      {Array.from({ length: count }, (_, idx) => (
        <SkeletonBlock key={idx} width={widths[idx % widths.length]} height={14} />
      ))}
    </div>
  );
}

export function SkeletonTable({ rows = 6, columns = 5 }: { rows?: number; columns?: number }) {
  return (
    <div className="table-wrap skeleton-table" role="status" aria-live="polite" aria-label="กำลังโหลดตารางข้อมูล">
      <span className="sr-only">กำลังโหลดข้อมูล...</span>
      <table className="data-table">
        <thead>
          <tr>
            {Array.from({ length: columns }, (_, c) => (
              <th key={c}>
                <SkeletonBlock width={c === 0 ? '60%' : '75%'} height={14} />
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {Array.from({ length: rows }, (_, r) => (
            <tr key={r}>
              {Array.from({ length: columns }, (_, c) => (
                <td key={c}>
                  <SkeletonBlock
                    width={c === 0 ? '55%' : c === columns - 1 ? '65%' : `${68 + ((r * 13 + c * 7) % 26)}%`}
                    height={14}
                  />
                </td>
              ))}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

export function SkeletonCards({ count = 4 }: { count?: number }) {
  return (
    <div className="skeleton-cards" role="status" aria-live="polite" aria-label="กำลังโหลดข้อมูล">
      <span className="sr-only">กำลังโหลดข้อมูล...</span>
      {Array.from({ length: count }, (_, idx) => (
        <div key={idx} className="skeleton-card">
          <SkeletonBlock width="45%" height={14} />
          <SkeletonBlock width="32%" height={26} />
          <SkeletonBlock width="80%" height={12} />
        </div>
      ))}
    </div>
  );
}

export function SkeletonReport() {
  return (
    <div className="skeleton-report" role="status" aria-live="polite" aria-label="กำลังโหลดรายงาน">
      <span className="sr-only">กำลังโหลดรายงาน...</span>
      <div className="skeleton-report-header">
        <SkeletonBlock width={240} height={26} />
        <SkeletonBlock width={140} height={16} />
      </div>
      <SkeletonCards count={4} />
      <div className="skeleton-report-body">
        <div className="skeleton-card">
          <SkeletonBlock width="40%" height={18} />
          <SkeletonBlock width="100%" height={180} radius={6} />
        </div>
        <div className="skeleton-card">
          <SkeletonBlock width="45%" height={18} />
          <SkeletonLines count={6} />
        </div>
      </div>
    </div>
  );
}

export function SkeletonDetail() {
  return (
    <div className="skeleton-detail" role="status" aria-live="polite" aria-label="กำลังโหลดรายละเอียดผังเมือง">
      <span className="sr-only">กำลังโหลดรายละเอียดผังเมือง...</span>
      <div className="detail-meta-grid">
        {Array.from({ length: 4 }, (_, idx) => (
          <div key={idx} className="skeleton-meta-item">
            <SkeletonBlock width="45%" height={12} />
            <SkeletonBlock width="80%" height={20} />
          </div>
        ))}
      </div>
      <div className="skeleton-detail-section">
        <SkeletonBlock width="30%" height={18} />
        <SkeletonLines count={4} />
      </div>
      <div className="skeleton-detail-section">
        <SkeletonBlock width="25%" height={18} />
        <SkeletonLines count={3} />
      </div>
    </div>
  );
}
