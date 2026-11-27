inherit "pike_test_common.pike";

#if constant(_Stdio.__HAVE_CONNECT_UNIX__) && constant(alarm) && \
    constant(System.EADDRINUSE) && constant(System.ECONNREFUSED)
enum { MISSING, STALE_SOCKET, LIVE_SOCKET, REGULAR_FILE };

protected void check_endpoint(string dir, string label, int fixture,
                              int during_startup, int expect_listener,
                              void|string stored_endpoint)
{
  string site = "json log " + label;
  string config_name = Roxen.short_name(site);
  string endpoint = stored_endpoint || "$JSONLOGDIR/" + config_name + ".jsonlog";
  string path = replace(endpoint, "$JSONLOGDIR", dir);
  string config_file = combine_path(dir, "..", config_name);

  Stdio.Port previous = Stdio.Port();
  if (fixture == REGULAR_FILE) {
    test_true(Stdio.write_file, path, "not a socket\n");
  } else if (fixture != MISSING) {
    if (!test_true(previous->bind_unix, path)) {
      return;
    }
    if (fixture == STALE_SOCKET) {
      previous->close();
    }
  }

  string setting = stored_endpoint &&
    "<var name='JSONLogEndpoints'><a><str>" + endpoint + "</str></a></var>";
  test_true(Stdio.write_file, config_file,
            "<roxen-config><region name='spider#0'>" + (setting || "") +
            "</region></roxen-config>\n");

  Stdio.Stat before = file_stat(path, 1);
  Configuration conf = during_startup ?
    test(roxen.enable_configuration, site, 1) :
    test(roxen.enable_configuration, site);
  Stdio.File client = Stdio.File();
  if (fixture == LIVE_SOCKET || (fixture == STALE_SOCKET && !expect_listener)) {
    test_equal(before->ino, lambda() { return file_stat(path, 1)?->ino; });
  }
  if (fixture == REGULAR_FILE) {
    test_equal("not a socket\n", Stdio.read_file, path);
  }
  if (expect_listener) {
    test_true(client->connect_unix, path);
  } else {
    test_false(client->connect_unix, path);
  }
  client->close();
  if (conf) {
    test(conf->stop);
    roxen.disable_configuration(site);
  }
  previous->close();
  rm(path);
  rm(config_file);
}
#endif

void run_tests(Configuration c)
{
#if constant(_Stdio.__HAVE_CONNECT_UNIX__) && constant(alarm) && \
    constant(System.EADDRINUSE) && constant(System.ECONNREFUSED)
  string dir = combine_path(getcwd(), roxen.query_configuration_dir(),
                            "_jsonlog");
  if (!test_true(mkdirhier, dir)) {
    return;
  }
  int expect_recovery = uname()->sysname == "Linux";
  check_endpoint(dir, "stale", STALE_SOCKET, 1, expect_recovery);
  check_endpoint(dir, "saved", STALE_SOCKET, 1, expect_recovery,
                 "$JSONLOGDIR/json_log_saved.jsonlog");
  check_endpoint(dir, "live", LIVE_SOCKET, 1, 1);
  check_endpoint(dir, "file", REGULAR_FILE, 1, 0);
  check_endpoint(dir, "missing", MISSING, 1, 1);
  check_endpoint(dir, "custom", STALE_SOCKET, 1, 0, "$JSONLOGDIR/custom.jsonlog");
  check_endpoint(dir, "runtime", STALE_SOCKET, 0, 0);
#endif
}
