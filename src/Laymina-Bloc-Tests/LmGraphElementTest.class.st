"
I test `LmGraphElement` and the parts of `LmBlocGraphBuilder` it relies on (`nodeAt:ifNone:`, `showOnlyIn:`, `showAll`): picking the element under the mouse through the spatial index of the result, and showing only the nodes and edges of an area, alone and inside `LmZoomPanElement`.
setUp builds `LmBlocGraphBuilder instanceCells` (91 class boxes laid out by a flow) without opening a space; points are in the coordinates of the graph element.
The index itself (`LmLayoutResult>>nodesAt:`, `nodesIn:`) is tested in `LmLayoutResultSearchTest`.
"
Class {
	#name : 'LmGraphElementTest',
	#superclass : 'TestCase',
	#instVars : [
		'builder',
		'element'
	],
	#category : 'Laymina-Bloc-Tests',
	#package : 'Laymina-Bloc-Tests'
}

{ #category : 'helpers' }
LmGraphElementTest >> centerOf: aNode [

	^ (builder result absoluteBoundsOf: aNode) center
]

{ #category : 'running' }
LmGraphElementTest >> setUp [

	super setUp.
	builder := LmBlocGraphBuilder instanceCells.
	element := builder build.
	element forceLayout
]

{ #category : 'tests' }
LmGraphElementTest >> testBuildAnswersAGraphElement [

	self assert: element class equals: LmGraphElement.
	self assert: element builder identicalTo: builder
]

{ #category : 'tests' }
LmGraphElementTest >> testMouseTargetIsInTheElementOfTheNodeAtThePoint [
	"Bloc's own BlElement>>hasChildren sends the deprecated notEmpty, so deprecations are ignored around the search."

	| node target nodeElement reaction |
	node := builder graph nodes last.
	nodeElement := builder nodeElementFor: node.
	reaction := Deprecation reaction.
	Deprecation reaction: IgnoreDeprecationReaction.
	[ target := element findMouseEventTargetAt: (element localPointToGlobal: (self centerOf: node)) ] ensure: [
		Deprecation reaction: reaction ].
	[ target isNil or: [ target == nodeElement ] ] whileFalse: [ target := target parent ].
	self assert: target identicalTo: nodeElement
]

{ #category : 'tests' }
LmGraphElementTest >> testNodeAtFollowsANodeDraggedAlone [

	| node |
	node := builder graph nodes first.
	builder move: node to: 5000 @ 5000.
	element forceLayout.
	self deny: builder showsResult.
	self assert: (builder nodeAt: 5001 @ 5001 ifNone: [ nil ]) identicalTo: node.
	self deny: (builder nodeAt: (self centerOf: node) ifNone: [ nil ]) identicalTo: node
]

{ #category : 'tests' }
LmGraphElementTest >> testNodeAtUsesTheIndexOfTheResult [

	| node |
	node := builder graph nodes last.
	self assert: builder showsResult.
	self assert: (builder nodeAt: (self centerOf: node) ifNone: [ nil ]) identicalTo: node.
	self assert: (builder nodeAt: -10 @ -10 ifNone: [ #none ]) equals: #none
]

{ #category : 'tests' }
LmGraphElementTest >> testShowOnlyInHidesTheNodesOutsideTheArea [

	| area |
	area := 0 @ 0 extent: builder result extent / 4.
	element showOnlyIn: area.
	self assertCollection: self visibleNodeElements hasSameElements: (builder result nodesIn: area).
	element showAll.
	self assert: self visibleNodeElements size equals: builder graph nodes size
]

{ #category : 'tests' }
LmGraphElementTest >> testShowOnlyInKeepsTheParentsOfShownNodes [
	"In a partition a child lies outside its parent; hiding the parent element would hide the child too."

	| partition graphElement node |
	partition := LmBlocGraphBuilder instancePartition.
	graphElement := partition build.
	graphElement forceLayout.
	node := (partition graph nodes first children flatCollect: [ :each | each children ]) detectMax: [ :each |
		        (partition result absoluteBoundsOf: each) area ].
	graphElement showOnlyIn: ((partition result absoluteBoundsOf: node) insetBy: 1).
	self assert: (partition nodeElementFor: node) isVisible.
	self assert: (partition nodeElementFor: node parent) isVisible.
	self assert: (partition nodeElementFor: node parent parent) isVisible
]

{ #category : 'tests' }
LmGraphElementTest >> testSunburstElementsAreShapedAsTheirArcs [

	| sunburst graphElement node nodeElement arc |
	sunburst := LmSunburstExamples instanceBasic.
	graphElement := sunburst build.
	graphElement forceLayout.
	node := sunburst graph children first children first.
	nodeElement := sunburst nodeElementFor: node.
	arc := sunburst result arcOf: node.
	self assert: nodeElement geometry class equals: BlAnnulusSectorGeometry.
	self assert: nodeElement extent equals: (2 * arc outerRadius) asPoint.
	self assert: (nodeElement localPointToGlobal: nodeElement extent / 2) equals: (graphElement localPointToGlobal: arc center)
]

{ #category : 'tests' }
LmGraphElementTest >> testSunburstPicksTheSliceUnderThePoint [

	| sunburst graphElement node |
	sunburst := LmSunburstExamples instanceBasic.
	graphElement := sunburst build.
	graphElement forceLayout.
	node := sunburst graph children first children first.
	self assert: (sunburst nodeAt: (sunburst result arcOf: node) centroid ifNone: [ nil ]) identicalTo: node
]

{ #category : 'tests' }
LmGraphElementTest >> testZoomPanShowsOnlyItsVisibleAreaAndAllWhenFitted [

	| view |
	view := LmZoomPanElement new
		        extent: 600 @ 400;
		        contentElement: element;
		        yourself.
	view forceLayout.
	view zoomBy: 4 around: 300 @ 200.
	self assertCollection: self visibleNodeElements hasSameElements: (builder result nodesIn: view visibleArea).
	self assert: self visibleNodeElements size < builder graph nodes size.
	view fit.
	self assert: self visibleNodeElements size equals: builder graph nodes size
]

{ #category : 'helpers' }
LmGraphElementTest >> visibleNodeElements [

	^ builder graph nodes select: [ :each | (builder nodeElementFor: each) isVisible ]
]
