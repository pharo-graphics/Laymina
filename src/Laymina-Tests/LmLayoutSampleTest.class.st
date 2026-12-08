"
I check that a layout sample builds its graph from its literal data alone, with a new layout set with the parameters it illustrates, and that every layout a user can choose has samples it can lay out.
"
Class {
	#name : 'LmLayoutSampleTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayoutSampleTest >> sample [

	^ LmLayoutSample new
		  name: 'Test';
		  edges: #( #( #a #b ) #( #a #b ) #( #b #c ) #( #c #c ) );
		  extents: #( #( #b 40 120 ) );
		  layoutClass: LmSugiyamaLayout;
		  parameters: { (#layerGap -> 70) };
		  yourself
]

{ #category : 'tests' }
LmLayoutSampleTest >> testBoxesHoldTheirChildrenUnderTheirOwnLayout [

	| graph box |
	graph := LmLayoutSample new
		         nodes: #( 'box' );
		         boxes: { ('box' -> #( #a #b )) };
		         layoutClass: LmHorizontalLineLayout;
		         boxLayoutClass: LmGridLayout parameters: { (#columns -> 1) };
		         graph.
	box := graph nodeFor: 'box'.
	self assert: (box children collect: [ :each | each model ] as: Array) equals: #( #a #b ).
	self assert: box layout columns equals: 1
]

{ #category : 'tests' }
LmLayoutSampleTest >> testEachGraphHasItsOwnLayout [

	| sample |
	sample := self sample.
	self deny: sample graph layout identicalTo: sample graph layout
]

{ #category : 'tests' }
LmLayoutSampleTest >> testEveryNamedLayoutHasSamplesItCanLayOut [
	"Lay out every sample of every named layout; the large samples make this slow, hence the time limit."

	self timeLimit: 30 seconds.
	LmLayout namedLayoutClasses do: [ :layoutClass |
		self denyEmpty: layoutClass samples.
		layoutClass samples do: [ :each |
			| graph |
			graph := each graph.
			graph computeLayout.
			self denyEmpty: graph nodes ] ]
]

{ #category : 'tests' }
LmLayoutSampleTest >> testExtentsGivenOrOfTheName [

	| graph |
	graph := self sample graph.
	self assert: (graph nodeFor: #b) extent equals: 40 @ 120.
	self assert: (graph nodeFor: #a) extent equals: 19 @ 22
]

{ #category : 'tests' }
LmLayoutSampleTest >> testGraphParametersSetTheGraph [

	| sample |
	sample := self sample.
	sample graphParameters: { (#router -> LmPolylineRouter new) }.
	self assert: sample graph router class identicalTo: LmPolylineRouter
]

{ #category : 'tests' }
LmLayoutSampleTest >> testInheritedSamplesUseTheSubclass [

	self assert: LmTreeLayout sampleSmallTree layout class identicalTo: LmTreeLayout
]

{ #category : 'tests' }
LmLayoutSampleTest >> testLayoutIsOfItsClassWithItsParameters [

	| layout |
	layout := self sample graph layout.
	self assert: layout class identicalTo: LmSugiyamaLayout.
	self assert: layout layerGap equals: 70
]

{ #category : 'tests' }
LmLayoutSampleTest >> testLayoutsWithoutSamplesOfTheirOwnTakeTheGeneralOnes [

	self assert: LmGridLayout sampleSelectors equals: (LmLayout sampleSelectorsOf: LmLayout class) asArray sorted
]

{ #category : 'tests' }
LmLayoutSampleTest >> testNodeCountIncludesTheChildrenOfBoxes [

	self assert: LmTreeLayout nestedSample nodeCount equals: 25
]

{ #category : 'tests' }
LmLayoutSampleTest >> testNodesAreTheEndsOfTheEdgesInOrder [

	self assert: (self sample graph nodes collect: [ :each | each model ] as: Array) equals: #( #a #b #c )
]

{ #category : 'tests' }
LmLayoutSampleTest >> testRepeatedPairsGiveParallelEdges [

	self assert: self sample graph edges size equals: 4
]

{ #category : 'tests' }
LmLayoutSampleTest >> testSamplesOfASubclassIncludeThoseOfItsSuperclasses [

	self assert: (LmTreeLayout sampleSelectors includesAll: LmForestLayout sampleSelectors)
]
