import urlUtilTest from './UrlUtil.test';
import versionUtilTest from './VersionUtil.test';
import graphQlErrorsTest from './GraphQlErrors.test';
import graphQlParseTest from './GraphQlParse.test';
import scraperIndexTest from './ScraperIndex.test';
import jobWaitTest from './JobWait.test';
import tasksStateTest from './TasksState.test';
import rowKeyTest from './RowKey.test';
import textTemplateTest from './TextTemplate.test';
import l10nTest from './L10n.test';

export default function testsuite() {
  urlUtilTest();
  versionUtilTest();
  graphQlErrorsTest();
  graphQlParseTest();
  scraperIndexTest();
  jobWaitTest();
  tasksStateTest();
  rowKeyTest();
  textTemplateTest();
  l10nTest();
}
