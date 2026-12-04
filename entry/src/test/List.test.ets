import cookieMergerTests from './CookieMerger.test';
import userModelTests from './UserModel.test';
import pagedBufferTests from './PagedBuffer.test';
import generationGuardTests from './GenerationGuard.test';

export default function testsuite() {
  cookieMergerTests();
  userModelTests();
  pagedBufferTests();
  generationGuardTests();
}
