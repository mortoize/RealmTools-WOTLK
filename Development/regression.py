import argparse
import json
import os
import sys
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]


class RecordedResult(unittest.TextTestResult):
    def __init__(self,*args,**kwargs):
        super().__init__(*args,**kwargs);self.outcomes=[]
    def addSuccess(self,test):
        super().addSuccess(test);self.outcomes.append((test.id(),'passed',''))
    def addFailure(self,test,error):
        super().addFailure(test,error);self.outcomes.append((test.id(),'failure',self._exc_info_to_string(error,test)))
    def addError(self,test,error):
        super().addError(test,error);self.outcomes.append((test.id(),'error',self._exc_info_to_string(error,test)))
    def addSkip(self,test,reason):
        super().addSkip(test,reason);self.outcomes.append((test.id(),'skipped',reason))


def main():
    parser=argparse.ArgumentParser();parser.add_argument('--source',type=Path);parser.add_argument('--report-dir',type=Path,default=ROOT/'Development/Build/source');parser.add_argument('--peer-zip',type=Path)
    args=parser.parse_args()
    from integration_contracts import prepare_peer
    peer_evidence=prepare_peer(args.peer_zip)
    if args.source:os.environ['REALMTOOLS_TEST_SOURCE']=str(args.source.resolve())
    suite=unittest.defaultTestLoader.discover(str(ROOT/'Development'),pattern='test_*.py')
    result=unittest.TextTestRunner(verbosity=2,resultclass=RecordedResult).run(suite)
    args.report_dir.mkdir(parents=True,exist_ok=True)
    root=ET.Element('testsuite',name='RealmTools_Lua51',tests=str(result.testsRun),failures=str(len(result.failures)),errors=str(len(result.errors)),skipped=str(len(result.skipped)))
    for name,state,detail in result.outcomes:
        item=ET.SubElement(root,'testcase',name=name,classname='RealmTools')
        if state!='passed':ET.SubElement(item,state).text=detail
    report=args.report_dir/'junit.xml';ET.ElementTree(root).write(report,encoding='utf-8',xml_declaration=True)
    parsed=ET.parse(report).getroot()
    complete=result.testsRun>0 and len(parsed.findall('testcase'))==result.testsRun==len(result.outcomes)
    passed=complete and result.wasSuccessful() and not result.skipped
    (args.report_dir/'results.json').write_text(json.dumps({'passed':passed,'tests':result.testsRun,'failures':len(result.failures),'errors':len(result.errors),'skipped':len(result.skipped),'report_validated':complete,'native_game_acceptance':False,'peer_contract':peer_evidence,'cases':[{'name':n,'state':s} for n,s,_ in result.outcomes]},indent=2)+'\n',encoding='utf-8',newline='\n')
    return 0 if passed else 1


if __name__=='__main__':sys.exit(main())
