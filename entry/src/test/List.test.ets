import cookieMergerTests from './CookieMerger.test';
import userModelTests from './UserModel.test';
import pagedBufferTests from './PagedBuffer.test';
import generationGuardTests from './GenerationGuard.test';
import skinConfigTests from './SkinConfig.test';
import articleMapperTests from './ArticleMapper.test';
import tabBarCollapseTests from './TabBarCollapse.test';

export default function testsuite() {
  cookieMergerTests();
  userModelTests();
  pagedBufferTests();
  generationGuardTests();
  skinConfigTests();
  articleMapperTests();
  tabBarCollapseTests();
}
