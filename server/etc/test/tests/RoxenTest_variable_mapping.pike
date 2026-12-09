#include <testsuite.h>

inherit "pike_test_common.pike";

int submit(Variable.Mapping var, array(string) keys, void|int deleted_row)
{
  RequestID id = roxen.InternalRequestID();
  string prefix = var->path() + ".";
  string form = var->render_form(id);
  string count = ((form / ("name='" + prefix + "count' value='"))[1] / "'")[0];
  id->real_variables = ([ prefix + "count": ({ count }) ]);
  foreach (keys; int row; string key) {
    id->real_variables[prefix + "set." + row + "a"] = ({ key });
    id->real_variables[prefix + "set." + row + "b"] = ({ "Value" });
  }
  if (deleted_row) {
    id->misc->do_not_goto = 1;
    id->real_variables[prefix + "delete." + (deleted_row - 1) + ".x"] = ({ "1" });
  }
  return var->set_from_form(id);
}

void run_tests(Configuration conf)
{
  Variable.CaseInsensitiveMapping var = Variable.CaseInsensitiveMapping(([ "Default": "Value", 1: "Other" ]));
  TEST_EQUAL(var->query(), ([ "default": "Value", 1: "Other" ]));
  TEST_EQUAL(var->encode(), ([ "Default": "Value", 1: "Other" ]));
  TEST_EQUAL(var->set(([ "Default": "Value", 1: "Other" ])), 0);

  TEST_TRUE(var->decode(([ "Key": "Mixed", "key": "Lower", "KEY": "Upper" ])));
  TEST_EQUAL(var->query(), ([ "key": "Lower" ]));
  TEST_EQUAL(sizeof(var->encode()), 3);
  TEST_TRUE(var->decode(([ "KEY": "Upper", "Key": "Mixed" ])));
  TEST_EQUAL(var->query(), ([ "key": "Mixed" ]));
  TEST_EQUAL(var->set(([ "KEY": "Upper", "Key": "Mixed" ])), 0);

  TEST_FALSE(submit(var, ({ "Dupe", "dupe" })));
  TEST_TRUE(has_value(var->get_warnings(), "Duplicate mapping keys"));
  TEST_EQUAL(var->encode(), ([ "KEY": "Upper", "Key": "Mixed" ]));
  TEST_FALSE(submit(var, ({ "Dupe", "Dupe" })));
  TEST_TRUE(has_value(var->get_warnings(), "Duplicate mapping keys"));

  TEST_TRUE(submit(var, ({ "MiXeD" })));
  TEST_FALSE(var->get_warnings());
  TEST_EQUAL(var->encode(), ([ "MiXeD": "Value" ]));
  TEST_EQUAL(var->query(), ([ "mixed": "Value" ]));
  TEST_TRUE(submit(var, ({ "Mixed" })));
  TEST_EQUAL(var->encode(), ([ "Mixed": "Value" ]));
  TEST_EQUAL(var->query(), ([ "mixed": "Value" ]));
  TEST_FALSE(submit(var, ({ "Mixed" })));

  TEST_FALSE(submit(var, ({ "Mixed", "mixed" })));
  TEST_FALSE(submit(var, ({ "Mixed" })));
  TEST_FALSE(var->get_warnings());

  TEST_TRUE(has_value(var->render_view(0), ">Mixed<"));
  TEST_TRUE(has_value(var->render_form(0), "Mixed"));

  Variable.Mapping ordinary = Variable.Mapping(([ "Key": 1, "key": 2 ]));
  TEST_EQUAL(ordinary->query(), ([ "Key": 1, "key": 2 ]));
  TEST_FALSE(submit(ordinary, ({ "Key", "Key" })));
  TEST_TRUE(has_value(ordinary->get_warnings(), "Duplicate mapping keys"));
  TEST_EQUAL(ordinary->query(), ([ "Key": 1, "key": 2 ]));
  TEST_TRUE(submit(ordinary, ({ "Key", "key" })));
  TEST_EQUAL(ordinary->query(), ([ "Key": "Value", "key": "Value" ]));
  TEST_TRUE(submit(ordinary, ({ "Key", "Key" }), 2));
  TEST_EQUAL(ordinary->query(), ([ "Key": "Value" ]));
}
