//! A mapping class

inherit Variable.Variable;

#include <roxen.h>

// Locale macros
//<locale-token project="roxen_config"> LOCALE </locale-token>

#define LOCALE(X,Y)    \
  ([string](mixed)Locale.translate("roxen_config",roxenp()->locale->get(),X,Y))

constant type = "Mapping";
int width = 40;

string transform_to_form( mixed what )
//! Override this function to do the value->form mapping for
//! individual elements in the array.
{
  return (string)what;
}

mixed transform_from_form( string what,mapping v )
{
  return what;
}

protected string form_key(string key)
  //! Return the key used to detect duplicates in the configuration editor.
{
  return key;
}

protected constant duplicate_key_warning = "Duplicate mapping keys are not allowed.\n";

protected int _current_count = time()*100+(gethrtime()/10000);
int(0..1) set_from_form(RequestID id)
{
  int rn, do_goto;
  mapping vl = get_form_vars(id);
  if( (int)vl[".count"] != _current_count )
    return 0;
  _current_count++;

  // Track rows by number so deleting one does not remove another row
  // with the same key.
  mapping(int:string) keys = ([]);
  foreach( indices(vl), string vv )
    if( sscanf( vv, ".set.%da", rn ) && vl[".set."+rn+"b"] ) {
      keys[rn] = vl[".set."+rn+"a"];
      m_delete(id->real_variables, path()+vv);
      m_delete(id->real_variables, path()+".set."+rn+"b");
    }

  foreach( indices(vl), string vv )
    if( sscanf( vv, ".delete.%d.x%*s", rn )==2 )
    {
      do_goto = 1;
      m_delete( id->real_variables, path()+vv );
      m_delete( keys, rn );
    }

  int add_row = !!vl[".new.x"];
  if (add_row) {
    do_goto = 1;
    m_delete(id->real_variables, path()+".new.x");
  }

  multiset(string) seen = (<>);
  foreach (values(keys) + (add_row ? ({ "" }) : ({})), string key) {
    string canonical = form_key(key);
    if (seen[canonical]) {
      set_warning(duplicate_key_warning);
      return 0;
    }
    seen[canonical] = 1;
  }
  if (get_warnings() == duplicate_key_warning)
    set_warning(0);

  mapping new = ([]);
  foreach (keys; int row; string key)
    new[key] = transform_from_form(vl[".set."+row+"b"], vl);
  if (add_row)
    new[""] = transform_from_form("", vl);

  if(equal(new,query_for_editing())) return 0;

  array b;
  mixed q = catch( b = verify_set_from_form( new ) );
  if( q || sizeof( b ) != 2 )
  {
    if( q )
      set_warning( q );
    else
      set_warning( "Internal error: Illegal sized array "
                   "from verify_set_from_form\n" );
    return 0;
  }

  int ret;
  if( b )
  {
    set_warning( b[0] );
    set( b[1] );
    ret = 1;
  }

  if( do_goto && !id->misc->do_not_goto )
  {
    RequestID nid = id;
    while( nid->misc->orig )
      nid = id->misc->orig;

    string section = RXML.get_var("section", "var");
    string query = nid->query;
    if( !query )
      query = "";
    else
      query += "&";

    //  The URL will get a fragment identifier below and since some
    //  broken browsers (MSIE) incorrectly includes the fragment in
    //  the last variable value we'll place section before random.
    query +=
      (section ? ("section=" + section + "&") : "") +
      "random=" + random(4949494);
    query += "&_roxen_wizard_id=" + Roxen.get_wizard_id_cookie(id);
    
    nid->misc->moreheads =
      ([
        "Location":nid->not_query+(nid->misc->path_info||"")+
        "?"+query+"#"+path(),
      ]);
    if( nid->misc->defines )
      nid->misc->defines[ " _error" ] = 302;
    else if( id->misc->defines )
      id->misc->defines[ " _error" ] = 302;
  }

  return ret;
}


array(string) render_row(string prefix, mixed val, int width)
{
  return ({ Variable.input( prefix+"a", val[0], width ),
            Variable.input( prefix+"b", val[1], width ) });
}

LocaleString key_title = LOCALE(376, "Name");
LocaleString val_title = LOCALE(473, "Value");

string render_view( RequestID id, void|mapping additional_args )
{
  mapping val = query_for_editing();
  string res = "<table>\n";

  if(sizeof(val))
  {
    res += "<tr><th align='left'>" + key_title + "</th>"
      "<th align='left'>" + val_title + "</th></tr>";
    foreach( sort(indices(val)), mixed var )
    {
      res += "<tr>\n"
        "<td><font size='-1'>"+var+
        "</font></td><td><font size='-1'>"
        +transform_to_form(val[var])+
        "</font></td>\n"
        "</tr>\n";
    }
  }
  res += "</table>\n\n";
  return res;
}

string render_form( RequestID id, void|mapping additional_args )
{
  string prefix = path()+".";
  int i;

#define BUTTON(X,Y) ("<submit-gbutton2 name='"+X+"'>"+Y+"</submit-gbutton2>")
  string res = "<a name='"+path()+"'>\n</a><table>\n"
    "<input type='hidden' name='"+prefix+"count' value='"+_current_count+"' />\n";

  mapping val = query_for_editing();

  if(sizeof(val)) {
    res += "<tr><th align='left'>" + key_title + "</th>"
      "<th align='left'>" + val_title + "</th></tr>";

    foreach( sort(indices(val)), mixed var ) {
      res += "<tr>\n<td><font size='-1'>"+
        render_row(prefix+"set."+i,
                   ({ var,transform_to_form(val[var]) }) ,
                   width) * "</font></td><td><font size='-1'>"
        + "</font></td>\n";
      res += "\n<td>"+
        BUTTON(prefix+"delete."+i, LOCALE(227, "Delete") )
        +"</td>";
      "</tr>";
      i++;
    }
  }

  res += "\n<tr><td colspan='3'>" +
     BUTTON(prefix+"new", LOCALE(297, "New row") )+
     "</td></tr></table>\n\n";

  return res;
}
