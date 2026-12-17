import { describe, it, expect } from '@ohos/hypium';
import { GraphQlParse, JobQueueParseResult } from '../main/ets/common/GraphQlParse';
import { GRAPHQL_PARSE_ERROR } from '../main/ets/common/GraphQlErrors';

export default function graphQlParseTest() {
  describe('GraphQlParse', () => {
    it('jobQueue_null_returns_empty', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('{"data":{"jobQueue":null}}');
      expect(r.errorText).assertEqual('');
      expect(r.jobs.length).assertEqual(0);
    });

    it('jobQueue_missing_returns_empty', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('{"data":{}}');
      expect(r.errorText).assertEqual('');
      expect(r.jobs.length).assertEqual(0);
    });

    it('data_null_or_missing_returns_empty', 0, () => {
      const r1: JobQueueParseResult = GraphQlParse.jobQueue('{"data":null}');
      expect(r1.errorText).assertEqual('');
      expect(r1.jobs.length).assertEqual(0);
      const r2: JobQueueParseResult = GraphQlParse.jobQueue('{}');
      expect(r2.errorText).assertEqual('');
      expect(r2.jobs.length).assertEqual(0);
      const r3: JobQueueParseResult = GraphQlParse.jobQueue('{"data":[]}');
      expect(r3.errorText).assertEqual('');
      expect(r3.jobs.length).assertEqual(0);
    });

    it('jobQueue_empty_array_returns_empty', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('{"data":{"jobQueue":[]}}');
      expect(r.errorText).assertEqual('');
      expect(r.jobs.length).assertEqual(0);
    });

    it('jobQueue_array_parsed', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue(
        '{"data":{"jobQueue":[{"id":"3","status":"RUNNING","description":"扫描","subTasks":["a"]}]}}');
      expect(r.errorText).assertEqual('');
      expect(r.jobs.length).assertEqual(1);
      expect(r.jobs[0].id).assertEqual('3');
      expect(r.jobs[0].status).assertEqual('RUNNING');
    });

    it('jobQueue_non_array_field_safe_empty', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('{"data":{"jobQueue":{"id":"1"}}}');
      expect(r.errorText).assertEqual('');
      expect(r.jobs.length).assertEqual(0);
    });

    it('invalid_json_returns_parse_error_text', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('');
      expect(r.errorText).assertEqual(GRAPHQL_PARSE_ERROR);
      const r2: JobQueueParseResult = GraphQlParse.jobQueue('{oops');
      expect(r2.errorText).assertEqual(GRAPHQL_PARSE_ERROR);
    });

    it('graphql_errors_return_error_text', 0, () => {
      const r: JobQueueParseResult = GraphQlParse.jobQueue('{"errors":[{"message":"boom"}]}');
      expect(r.errorText).assertEqual('boom');
      const r2: JobQueueParseResult = GraphQlParse.jobQueue('{"errors":[{}]}');
      expect(r2.errorText).assertEqual('服务端返回错误');
    });
  });
}
