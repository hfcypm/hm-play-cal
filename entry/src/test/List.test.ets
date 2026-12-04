import cookieMergerTests from './CookieMerger.test';
import userModelTests from './UserModel.test';
import pagedBufferTests from './PagedBuffer.test';

export default function testsuite() {
  cookieMergerTests();
  userModelTests();
  pagedBufferTests();
}
