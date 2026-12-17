import { describe, it, expect } from '@ohos/hypium';
import { GraphQlErrors, GraphQlErrorInspect, GRAPHQL_ERROR_FALLBACK } from '../main/ets/common/GraphQlErrors';

export default function graphQlErrorsTest() {
  describe('GraphQlErrors', () => {
    it('no_errors_returns_clean_inspect', 0, () => {
      const r: GraphQlErrorInspect = GraphQlErrors.inspect('{"data":{"jobQueue":null}}');
      expect(r.parseError).assertFalse();
      expect(r.hasError).assertFalse();
      expect(r.message).assertEqual('');
    });

    it('empty_response_is_parse_error', 0, () => {
      expect(GraphQlErrors.inspect('').parseError).assertTrue();
      expect(GraphQlErrors.inspect('   ').parseError).assertTrue();
      expect(GraphQlErrors.inspect(undefined).parseError).assertTrue();
    });

    it('invalid_json_is_parse_error_not_syntax_error', 0, () => {
      let r: GraphQlErrorInspect = new GraphQlErrorInspect();
      let threw: boolean = false;
      try {
        r = GraphQlErrors.inspect('{"data":');
      } catch (e) {
        threw = true;
      }
      expect(threw).assertFalse();
      expect(r.parseError).assertTrue();
      expect(GraphQlErrors.inspect('not json').parseError).assertTrue();
    });

    it('non_object_json_is_parse_error', 0, () => {
      expect(GraphQlErrors.inspect('[]').parseError).assertTrue();
      expect(GraphQlErrors.inspect('null').parseError).assertTrue();
      expect(GraphQlErrors.inspect('123').parseError).assertTrue();
    });

    it('empty_errors_array_means_no_error', 0, () => {
      const r: GraphQlErrorInspect = GraphQlErrors.inspect('{"data":{},"errors":[]}');
      expect(r.parseError).assertFalse();
      expect(r.hasError).assertFalse();
    });

    it('errors_array_message_extracted', 0, () => {
      const r: GraphQlErrorInspect = GraphQlErrors.inspect(
        '{"data":null,"errors":[{"message":"未知字段 foo"},{"message":"second"}]}');
      expect(r.hasError).assertTrue();
      expect(r.message).assertEqual('未知字段 foo');
    });

    it('errors_array_missing_or_empty_message_uses_neutral_fallback', 0, () => {
      const r1: GraphQlErrorInspect = GraphQlErrors.inspect('{"errors":[{}]}');
      expect(r1.hasError).assertTrue();
      expect(r1.message).assertEqual(GRAPHQL_ERROR_FALLBACK);
      expect(r1.message).assertEqual('服务端返回错误');
      const r2: GraphQlErrorInspect = GraphQlErrors.inspect('{"errors":[{"message":"   "}]}');
      expect(r2.message).assertEqual('服务端返回错误');
    });

    it('non_array_errors_object_and_string_safe', 0, () => {
      const obj: GraphQlErrorInspect = GraphQlErrors.inspect('{"errors":{"message":"字段错误"}}');
      expect(obj.hasError).assertTrue();
      expect(obj.message).assertEqual('字段错误');
      const str: GraphQlErrorInspect = GraphQlErrors.inspect('{"errors":"直接字符串错误"}');
      expect(str.hasError).assertTrue();
      expect(str.message).assertEqual('直接字符串错误');
    });

    it('non_array_errors_without_message_does_not_throw', 0, () => {
      let r: GraphQlErrorInspect = new GraphQlErrorInspect();
      let threw: boolean = false;
      try {
        r = GraphQlErrors.inspect('{"errors":42}');
      } catch (e) {
        threw = true;
      }
      expect(threw).assertFalse();
      expect(r.hasError).assertTrue();
      expect(r.message).assertEqual('服务端返回错误');
    });

    it('errors_array_first_item_null_or_string_safe', 0, () => {
      expect(GraphQlErrors.inspect('{"errors":[null]}').message).assertEqual('服务端返回错误');
      expect(GraphQlErrors.inspect('{"errors":["第一行"]}').message).assertEqual('第一行');
    });
  });
}
