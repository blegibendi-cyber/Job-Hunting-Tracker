create table companies (
  id         bigint generated always as identity primary key,
  name       text not null unique,
  location   text,
  notes      text,
  created_at timestamptz not null default now()
);

create table cv_versions (
  id          bigint generated always as identity primary key,
  name        text not null unique,
  description text,
  created_at  timestamptz not null default now()
);

create table applications (
  id             bigint generated always as identity primary key,
  company_id     bigint not null references companies(id),
  cv_version_id  bigint references cv_versions(id),
  role_title     text not null,
  track          text not null check (track in
                   ('Full-stack','Mobile','Backend','DevOps','Data','QA','Other')),
  tier           char(1) check (tier in ('A','B','C')),
  fit_score      smallint check (fit_score between 0 and 10),
  status         text not null check (status in
                   ('Researching','Applied','Followed up','Screening call','Interview',
                    'Technical test','Offer','Rejected','Ghosted','Withdrawn')),
  date_applied   date,
  follow_up_date date,
  contact_person text,
  notes          text,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create table status_history (
  id             bigint generated always as identity primary key,
  application_id bigint not null references applications(id) on delete cascade,
  status         text not null,
  changed_at     timestamptz not null default now(),
  note           text
);

create index idx_applications_company    on applications(company_id);
create index idx_applications_cv_version on applications(cv_version_id);
create index idx_applications_status     on applications(status);
create index idx_status_history_app_time on status_history(application_id, changed_at);

alter table companies      enable row level security;
alter table cv_versions    enable row level security;
alter table applications   enable row level security;
alter table status_history enable row level security;