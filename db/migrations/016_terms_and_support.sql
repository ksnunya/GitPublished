ALTER TABLE campaign ADD COLUMN terms_revision integer NOT NULL DEFAULT 1;
ALTER TABLE campaign ADD COLUMN approved_terms text NOT NULL DEFAULT '';
CREATE TABLE terms_proposal (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  campaign_id uuid NOT NULL REFERENCES campaign,
  proposed_by uuid NOT NULL REFERENCES account,
  body text NOT NULL CHECK (length(body) <= 3000),
  state text NOT NULL DEFAULT 'pending' CHECK (state IN ('pending','approved','rejected')),
  reviewed_by uuid REFERENCES account,
  decision text,
  created_at timestamptz NOT NULL DEFAULT now(),
  reviewed_at timestamptz
);
CREATE UNIQUE INDEX one_terms_proposal ON terms_proposal(campaign_id) WHERE state='pending';
CREATE TABLE accepted_terms (
  enrollment_id uuid NOT NULL REFERENCES enrollment,
  tester_id uuid NOT NULL REFERENCES account,
  campaign_id uuid NOT NULL REFERENCES campaign,
  version text NOT NULL,
  snapshot text NOT NULL,
  accepted_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  PRIMARY KEY(enrollment_id,version)
);
CREATE FUNCTION protect_accepted_terms() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Accepted terms are immutable';
END;
$$;
CREATE TRIGGER keep_accepted_terms BEFORE UPDATE OR DELETE ON accepted_terms
FOR EACH ROW EXECUTE FUNCTION protect_accepted_terms();
CREATE INDEX accepted_by_tester ON accepted_terms(tester_id,accepted_at);
ALTER TABLE support_case ADD COLUMN recipient text NOT NULL DEFAULT 'administrator'
  CHECK(recipient IN ('administrator','developer','both'));
ALTER TABLE support_case ADD COLUMN developer_id uuid REFERENCES account;
ALTER TABLE support_case ADD CONSTRAINT valid_recipient CHECK (
  (recipient='administrator' AND developer_id IS NULL) OR
  (recipient IN ('developer','both') AND developer_id IS NOT NULL AND enrollment_id IS NOT NULL AND kind='support')
);
CREATE TABLE case_reply (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  case_id bigint NOT NULL REFERENCES support_case,
  sender_id uuid NOT NULL REFERENCES account,
  message text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE INDEX case_thread ON case_reply(case_id,id);
