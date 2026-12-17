import urlUtilTest from './UrlUtil.test';
import versionUtilTest from './VersionUtil.test';
import graphQlErrorsTest from './GraphQlErrors.test';
import graphQlParseTest from './GraphQlParse.test';
import scraperIndexTest from './ScraperIndex.test';
import jobWaitTest from './JobWait.test';
import tasksStateTest from './TasksState.test';

export default function testsuite() {
  urlUtilTest();
  versionUtilTest();
  graphQlErrorsTest();
  graphQlParseTest();
  scraperIndexTest();
  jobWaitTest();
  tasksStateTest();
}
