using MDD4All.EAFacade.DataAccess.Cached;
using EAAPI = MDD4All.EAFacade.DataModels.Contracts;

namespace TestEaFacade
{
    internal class Program
    {
        static void Main(string[] args)
        {
            CachedRepository cachedRepository = new CachedRepository();

            cachedRepository.OpenFile(@"c:\work_claude\MCP4EA\EA\TestModel.eapx");

            cachedRepository.ShowWindow(1);

            foreach(EAAPI.Package package in cachedRepository.Models)
            {
                ;
            }

            cachedRepository.CloseFile();
            cachedRepository.Exit();
        }
    }
}
